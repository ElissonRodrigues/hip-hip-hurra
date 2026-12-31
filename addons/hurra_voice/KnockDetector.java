package br.com.hiphiphurra.voice;

/**
 * Reconhece uma batida leve na borda de baixo (ou de cima) do celular pelo acelerômetro.
 * Batida: tranco de poucos milissegundos, ao longo do aparelho, com ele calmo antes e logo depois.
 * Andar, balançar ou pegar o celular falham em pelo menos uma dessas condições.
 */
final class KnockDetector {
    static final float MIN_JOLT = 2.5f; // m/s², já sem a gravidade e os movimentos lentos
    static final float AXIS_DOMINANCE = 1.2f; // o eixo do comprimento precisa dominar os outros
    static final float MAX_TREMOR = 0.9f; // m/s², trancos permitidos na janela de calma
    static final float MAX_SWAY = 1.6f; // m/s², variação lenta permitida na janela de calma
    static final float MAX_RESIDUE = 0.5f; // fração do tranco que ainda pode restar depois
    private static final float FILTER_S = 0.04f;
    private static final long MS = 1_000_000L;
    private static final long CALM_NS = 600 * MS, JOLT_START_NS = 30 * MS;
    private static final long SETTLE_NS = 90 * MS, CONFIRM_NS = 160 * MS;
    private static final int CAPACITY = 512; // mais de 1 s, mesmo a 400 leituras por segundo

    private final long[] times = new long[CAPACITY];
    private final float[] tremor = new float[CAPACITY];
    private final float[][] slow = new float[3][CAPACITY];
    private final float[] average = new float[3];
    private int total;
    private long start, candidate;
    private float peak, residue;

    void reset() {
        total = 0;
        candidate = 0;
    }

    /** Recebe uma leitura (tempo em ns, m/s²) e devolve true quando uma batida se confirma. */
    boolean addReading(long now, float x, float y, float z) {
        float[] a = {x, y, z};
        if (total == 0) {
            start = now;
            System.arraycopy(a, 0, average, 0, 3);
        }
        float dt = total == 0 ? 0 : (now - times[(total - 1) % CAPACITY]) / 1e9f;
        float weight = dt / (FILTER_S + dt);
        float[] fast = new float[3];
        int i = total % CAPACITY;
        for (int e = 0; e < 3; e++) {
            fast[e] = a[e] - average[e];
            average[e] += weight * fast[e];
            slow[e][i] = average[e];
        }
        float sideways = Math.max(Math.abs(fast[0]), Math.abs(fast[2]));
        float lengthwise = Math.abs(fast[1]);
        times[i] = now;
        tremor[i] = Math.max(sideways, lengthwise);
        total++;

        if (candidate != 0) {
            long elapsed = now - candidate;
            if (elapsed < JOLT_START_NS)
                peak = Math.max(peak, tremor[i]);
            if (elapsed > SETTLE_NS)
                residue = Math.max(residue, tremor[i]);
            if (elapsed < CONFIRM_NS)
                return false;
            candidate = 0;
            return residue < Math.max(peak * MAX_RESIDUE, MAX_TREMOR);
        }
        if (lengthwise >= MIN_JOLT && lengthwise >= sideways * AXIS_DOMINANCE && wasCalm(now)) {
            candidate = now;
            peak = lengthwise;
            residue = 0;
        }
        return false;
    }

    private boolean wasCalm(long now) {
        if (now - start < CALM_NS)
            return false;
        float[] lowest = {1e9f, 1e9f, 1e9f}, highest = {-1e9f, -1e9f, -1e9f};
        for (int k = total - 1; k >= 0 && k > total - CAPACITY; k--) {
            int i = k % CAPACITY;
            long age = now - times[i];
            if (age > CALM_NS)
                break;
            if (age < JOLT_START_NS)
                continue;
            if (tremor[i] > MAX_TREMOR)
                return false;
            for (int e = 0; e < 3; e++) {
                lowest[e] = Math.min(lowest[e], slow[e][i]);
                highest[e] = Math.max(highest[e], slow[e][i]);
                if (highest[e] - lowest[e] > MAX_SWAY)
                    return false;
            }
        }
        return true;
    }
}
