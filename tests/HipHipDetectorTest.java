package br.com.hiphiphurra.voice;

import java.io.File;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.file.Files;

/**
 * Passa gravações (wav, 16 kHz, mono) pelo detector do app. Uso: HipHipDetectorTest positive
 * negative [count]
 */
public class HipHipDetectorTest {
    static boolean recognizes(HipHipDetector d, File f) throws Exception {
        ByteBuffer b =
                ByteBuffer.wrap(Files.readAllBytes(f.toPath())).order(ByteOrder.LITTLE_ENDIAN);
        b.position(44);
        short[] audio = new short[b.remaining() / 2 + 16000]; // um pouco de silêncio antes e depois
        b.asShortBuffer().get(audio, 8000, b.remaining() / 2);
        java.util.Random random = new java.util.Random(1);
        for (int i = 0; i < audio.length; i++)
            audio[i] = (short) Math.max(
                    -32768, Math.min(32767, audio[i] * 0.4 + random.nextGaussian() * 25));
        d.reset();
        boolean found = false;
        for (int i = 0; i < audio.length; i += 640) {
            found |= d.process(java.util.Arrays.copyOfRange(audio, i, i + 640),
                    Math.min(640, audio.length - i));
        }
        return found;
    }

    public static void main(String[] a) throws Exception {
        HipHipDetector d = new HipHipDetector();
        int errors = 0;
        for (int k = 0; k < 2; k++) {
            int found = 0;
            File[] files = new File(a[k]).listFiles((p, n) -> n.endsWith(".wav"));
            for (File f : files) {
                boolean matched = recognizes(d, f);
                if (matched)
                    found++;
                if (matched != (k == 0)) {
                    errors++;
                    if (a.length < 3)
                        System.err.println("errou: " + f);
                }
            }
            if (a.length > 2)
                System.out.println(a[k] + ": reconheceu " + found + " de " + files.length);
        }
        if (a.length < 3 && errors > 0)
            throw new AssertionError(errors + " gravações erradas");
        System.out.println("hip hip ok");
    }
}
