package br.com.hiphiphurra.voice;

/** Sinais sintéticos a 200 leituras por segundo. Roda dentro do build.sh. */
public class KnockDetectorTest {
    interface Signal {
        double at(double t);
    }

    static double jolt(double t, double strength) {
        return t < 0 || t > 0.015 ? 0 : strength * Math.sin(Math.PI * t / 0.015);
    }

    static int countKnocks(Signal y, Signal z) {
        KnockDetector d = new KnockDetector();
        int n = 0;
        for (int i = 0; i < 2000; i++) {
            double t = i / 200.0;
            if (d.addReading((long) (t * 1e9) + 1, 0, (float) (7 + y.at(t)), (float) (7 + z.at(t))))
                n++;
        }
        return n;
    }

    static void check(String label, int expected, int actual) {
        if (expected != actual)
            throw new AssertionError(label + ": esperava " + expected + ", veio " + actual);
    }

    public static void main(String[] args) {
        Signal nothing = t -> 0;
        Signal walking = t -> 2.5 * Math.sin(2 * Math.PI * 2 * t) + jolt(t % 0.5, 5);
        check("parado", 0, countKnocks(nothing, nothing));
        check("batida leve", 1, countKnocks(t -> jolt(t - 3, 5), nothing));
        check("duas batidas separadas", 2,
                countKnocks(t -> jolt(t - 3, 5) + jolt(t - 6, 5), nothing));
        check("andando", 0, countKnocks(walking, walking));
        check("toque na tela", 0, countKnocks(t -> jolt(t - 3, 2), t -> jolt(t - 3, 6)));
        check("levantar o celular", 0,
                countKnocks(t -> 4 * Math.sin(Math.min(t, 1) * Math.PI), nothing));
        System.out.println("detector ok");
    }
}
