package br.com.hiphiphurra.voice;

import java.io.DataInputStream;
import java.io.IOException;
import java.io.InputStream;

/**
 * Reconhece "hip hip" (e "ripi ripi", "ip ip"...) no som do microfone, sem internet.
 * Uma rede pequena olha os últimos 1,4 s de som. Os cálculos precisam ser iguais aos de
 * tools/voice/base.py, que preparou os pesos em model.bin.
 */
final class HipHipDetector {
    static final int SAMPLE_RATE = 16000;
    static final float CONFIDENCE = 0.5f;
    private static final int FRAME_SIZE = 400, HOP = 160, FFT = 512;

    /** Convolução no tempo seguida de ReLU. Pesos na ordem saída, entrada, posição. */
    private static final class Layer {
        int outputs, kernel, stride;
        float[] weights, bias;
    }

    private final int bands, steps;
    private final int[] limits;
    private final Layer[] layers;
    private final float[] outputWeights;
    private final float outputBias;

    private final double[] hann = new double[FRAME_SIZE];
    private final double[] audio = new double[FRAME_SIZE]; // circular: as últimas amostras
    private final float[][] history; // circular: um passo de 20 ms por linha
    private double[] partial; // primeiro dos dois quadros do passo
    private long sampleCount, frameCount, stepIndex;
    private float previous;

    HipHipDetector() throws IOException {
        InputStream file = HipHipDetector.class.getResourceAsStream("model.bin");
        if (file == null)
            throw new IOException("model.bin não veio no app");
        try (DataInputStream d = new DataInputStream(new java.io.BufferedInputStream(file))) {
            bands = d.readInt();
            steps = d.readInt();
            limits = new int[bands + 1];
            for (int i = 0; i <= bands; i++) limits[i] = d.readInt();
            layers = new Layer[d.readInt()];
            int inputs = bands;
            for (int i = 0; i < layers.length; i++) {
                Layer c = layers[i] = new Layer();
                c.outputs = d.readInt();
                c.kernel = d.readInt();
                c.stride = d.readInt();
                c.weights = readFloats(d, c.outputs * inputs * c.kernel);
                c.bias = readFloats(d, c.outputs);
                inputs = c.outputs;
            }
            outputWeights = readFloats(d, d.readInt());
            outputBias = d.readFloat();
        }
        for (int i = 0; i < FRAME_SIZE; i++)
            hann[i] = 0.5 - 0.5 * Math.cos(2 * Math.PI * i / FRAME_SIZE);
        history = new float[steps][bands];
        reset();
    }

    private static float[] readFloats(DataInputStream d, int n) throws IOException {
        float[] v = new float[n];
        for (int i = 0; i < n; i++) v[i] = d.readFloat();
        return v;
    }

    void reset() {
        sampleCount = frameCount = stepIndex = 0;
        previous = 0;
        partial = null;
        java.util.Arrays.fill(audio, 0);
        for (float[] row : history) java.util.Arrays.fill(row, 3f); // log10 do silêncio
    }

    /** Recebe som de 16 kHz e devolve true quando reconhece "hip hip". */
    boolean process(short[] data, int n) {
        boolean found = false;
        for (int i = 0; i < n; i++) {
            audio[(int) (sampleCount++ % FRAME_SIZE)] = data[i];
            if (sampleCount >= FRAME_SIZE && (sampleCount - FRAME_SIZE) % HOP == 0)
                found |= processFrame();
        }
        return found;
    }

    private boolean processFrame() {
        double[] energy = energies();
        if (frameCount++ % 2 == 0) {
            partial = energy;
            return false;
        }
        float[] row = history[(int) (stepIndex++ % steps)];
        for (int f = 0; f < bands; f++)
            row[f] = (float) Math.log10((partial[f] + energy[f]) / 2 + 1e3);
        if (stepIndex % 2 != 0)
            return false;
        // Duas janelas seguidas precisam concordar, para um estalo isolado não valer.
        float current = score();
        boolean found = Math.min(current, previous) > CONFIDENCE;
        previous = current;
        return found;
    }

    private double[] energies() {
        double[] re = new double[FFT], im = new double[FFT];
        for (int i = 0; i < FRAME_SIZE; i++)
            re[i] = audio[(int) ((sampleCount + i) % FRAME_SIZE)] * hann[i];
        fft(re, im);
        double[] e = new double[bands];
        for (int f = 0; f < bands; f++) {
            for (int k = limits[f]; k < limits[f + 1]; k++) e[f] += re[k] * re[k] + im[k] * im[k];
            e[f] /= limits[f + 1] - limits[f];
        }
        return e;
    }

    private float score() {
        float highest = -1e9f;
        for (float[] row : history)
            for (float v : row) highest = Math.max(highest, v);
        float[][] h = new float[bands][steps]; // [canal][tempo]
        for (int p = 0; p < steps; p++) {
            float[] row = history[(int) ((stepIndex + p) % steps)];
            for (int f = 0; f < bands; f++) h[f][p] = Math.max(-1f, (row[f] - highest) / 2.5f + 1f);
        }
        for (Layer c : layers) h = convolve(c, h);
        float z = outputBias;
        int i = 0;
        for (float[] channel : h)
            for (float v : channel) z += v * outputWeights[i++];
        return (float) (1 / (1 + Math.exp(-z)));
    }

    private static float[][] convolve(Layer c, float[][] h) {
        int outputLength = (h[0].length - c.kernel) / c.stride + 1;
        float[][] result = new float[c.outputs][outputLength];
        for (int o = 0; o < c.outputs; o++) {
            for (int t = 0; t < outputLength; t++) {
                float v = c.bias[o];
                int w = o * h.length * c.kernel;
                for (float[] channel : h)
                    for (int k = 0; k < c.kernel; k++)
                        v += channel[t * c.stride + k] * c.weights[w++];
                result[o][t] = Math.max(0, v);
            }
        }
        return result;
    }

    private static void fft(double[] re, double[] im) {
        int n = re.length;
        for (int i = 1, j = 0; i < n; i++) {
            int bit = n >> 1;
            for (; (j & bit) != 0; bit >>= 1) j ^= bit;
            j ^= bit;
            if (i < j) {
                double t = re[i];
                re[i] = re[j];
                re[j] = t;
            }
        }
        for (int t = 2; t <= n; t <<= 1) {
            for (int k = 0; k < t / 2; k++) {
                double c = Math.cos(-2 * Math.PI * k / t), s = Math.sin(-2 * Math.PI * k / t);
                for (int a = k; a < n; a += t) {
                    int b = a + t / 2;
                    double x = re[b] * c - im[b] * s, y = re[b] * s + im[b] * c;
                    re[b] = re[a] - x;
                    im[b] = im[a] - y;
                    re[a] += x;
                    im[a] += y;
                }
            }
        }
    }
}
