package com.mounsokdara.video_player.library

import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import java.io.File
import java.nio.ByteBuffer

/**
 * Lossless re-format of a video into a regular MP4 (no re-encoding, so it is fast and keeps quality).
 *
 * Fixes files whose header has no duration or no seek index, for example fragmented MP4 from some
 * recorders or downloaders: the player shows 0:00 and cannot seek. The samples are copied as they are
 * and the muxer writes a normal header with the real duration and a full seek table.
 */
object Remuxer {
    private const val DEFAULT_BUFFER = 8 * 1024 * 1024

    /** Output path next to the source: "name (fixed).mp4", "name (fixed 2).mp4", ... */
    fun outputFor(src: File): File {
        val base = src.nameWithoutExtension
        var out = File(src.parentFile, "$base (fixed).mp4")
        var n = 2
        while (out.exists()) {
            out = File(src.parentFile, "$base (fixed $n).mp4")
            n++
        }
        return out
    }

    /** Returns the new file path. Throws on failure (the partial output is removed). */
    fun remux(srcPath: String): String {
        val src = File(srcPath)
        require(src.isFile) { "Source file not found" }
        val dst = outputFor(src)
        val tmp = File(dst.parentFile, dst.name + ".part")
        val extractor = MediaExtractor()
        var muxer: MediaMuxer? = null
        var started = false
        try {
            extractor.setDataSource(src.absolutePath)
            muxer = MediaMuxer(tmp.absolutePath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
            val map = HashMap<Int, Int>()
            var bufSize = DEFAULT_BUFFER
            for (i in 0 until extractor.trackCount) {
                val f = extractor.getTrackFormat(i)
                val mime = f.getString(MediaFormat.KEY_MIME) ?: continue
                if (!mime.startsWith("video/") && !mime.startsWith("audio/")) continue
                if (mime.startsWith("video/") && f.containsKey(MediaFormat.KEY_ROTATION)) {
                    muxer.setOrientationHint(f.getInteger(MediaFormat.KEY_ROTATION))
                }
                if (f.containsKey(MediaFormat.KEY_MAX_INPUT_SIZE)) {
                    bufSize = maxOf(bufSize, f.getInteger(MediaFormat.KEY_MAX_INPUT_SIZE))
                }
                map[i] = muxer.addTrack(f)
                extractor.selectTrack(i)
            }
            require(map.isNotEmpty()) { "No video or audio track to copy" }
            muxer.start()
            started = true
            val buf = ByteBuffer.allocate(bufSize)
            val info = MediaCodec.BufferInfo()
            while (true) {
                buf.clear()
                val size = extractor.readSampleData(buf, 0)
                if (size < 0) break
                val track = map[extractor.sampleTrackIndex]
                if (track != null) {
                    info.set(0, size, extractor.sampleTime.coerceAtLeast(0L), extractor.sampleFlags and MediaCodec.BUFFER_FLAG_KEY_FRAME)
                    muxer.writeSampleData(track, buf, info)
                }
                extractor.advance()
            }
            muxer.stop()
            started = false
            muxer.release()
            muxer = null
            extractor.release()
            if (!tmp.renameTo(dst)) throw IllegalStateException("Could not save the fixed file")
            return dst.absolutePath
        } catch (t: Throwable) {
            try { if (started) muxer?.stop() } catch (_: Throwable) {}
            try { muxer?.release() } catch (_: Throwable) {}
            try { extractor.release() } catch (_: Throwable) {}
            tmp.delete()
            throw t
        }
    }
}
