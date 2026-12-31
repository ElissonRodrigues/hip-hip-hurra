package br.com.hiphiphurra.voice;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.hardware.Sensor;
import android.hardware.SensorEvent;
import android.hardware.SensorEventListener;
import android.hardware.SensorManager;
import android.media.AudioFormat;
import android.media.AudioRecord;
import android.media.MediaRecorder;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import java.io.IOException;
import java.util.Set;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

/**
 * Escuta o microfone até ouvir "hip hip" ou acabar o tempo, e avisa batidas no aparelho.
 * Os sinais saem da thread principal; a gravação corre na dela.
 */
public class HurraVoice extends GodotPlugin implements SensorEventListener {
    private static final int LISTEN_S = 6; // dá para repetir algumas vezes num toque só
    private static final int SENSOR_INTERVAL_US =
            5000; // o mais rápido permitido sem permissão especial

    private final Handler mainHandler = new Handler(Looper.getMainLooper());
    private final KnockDetector detector = new KnockDetector();
    private volatile Thread listener; // null quando ninguém está ouvindo

    public HurraVoice(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "HurraVoice";
    }

    @Override
    public Set<SignalInfo> getPluginSignals() {
        return Set.of(new SignalInfo("heard"), new SignalInfo("knocked"),
                new SignalInfo("failed", String.class));
    }

    @UsedByGodot
    public void startKnockDetection() {
        mainHandler.post(this::registerSensor);
    }

    private void registerSensor() {
        Activity activity = getActivity();
        if (activity == null)
            return;
        SensorManager sensors = activity.getSystemService(SensorManager.class);
        Sensor accelerometer = sensors.getDefaultSensor(Sensor.TYPE_ACCELEROMETER);
        if (accelerometer == null)
            return;
        sensors.unregisterListener(this);
        detector.reset();
        sensors.registerListener(this, accelerometer, SENSOR_INTERVAL_US, mainHandler);
    }

    private void unregisterSensor() {
        Activity activity = getActivity();
        if (activity != null)
            activity.getSystemService(SensorManager.class).unregisterListener(this);
    }

    @Override
    public void onSensorChanged(SensorEvent e) {
        if (detector.addReading(e.timestamp, e.values[0], e.values[1], e.values[2]))
            emitSignal("knocked");
    }

    @Override
    public void onAccuracyChanged(Sensor s, int accuracy) {}

    @UsedByGodot
    public void startListening() {
        mainHandler.post(this::beginListening);
    }

    @UsedByGodot
    public void stopListening() {
        mainHandler.post(this::endListening);
    }

    private void beginListening() {
        endListening();
        Thread thread = new Thread(this::recordLoop, "hip-hip");
        listener = thread;
        thread.start();
    }

    private void endListening() {
        listener = null;
    } // a gravação percebe e solta o microfone

    @SuppressLint("MissingPermission") // o jogo pede a permissão antes de chamar startListening()
    private void recordLoop() {
        AudioRecord microphone = null;
        try {
            HipHipDetector hipHipDetector = new HipHipDetector();
            int minimum = AudioRecord.getMinBufferSize(HipHipDetector.SAMPLE_RATE,
                    AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT);
            microphone = new AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION,
                    HipHipDetector.SAMPLE_RATE, AudioFormat.CHANNEL_IN_MONO,
                    AudioFormat.ENCODING_PCM_16BIT, Math.max(minimum, HipHipDetector.SAMPLE_RATE));
            microphone.startRecording();
            if (microphone.getRecordingState() != AudioRecord.RECORDSTATE_RECORDING)
                throw new IllegalStateException("ocupado");
            short[] audio = new short[HipHipDetector.SAMPLE_RATE / 25];
            int loudest = 0;
            for (int samplesRead = 0; samplesRead < LISTEN_S * HipHipDetector.SAMPLE_RATE;) {
                int n = microphone.read(audio, 0, audio.length);
                if (listener != Thread.currentThread())
                    return;
                if (n <= 0)
                    throw new IllegalStateException("leitura " + n);
                samplesRead += n;
                for (int i = 0; i < n; i++) loudest = Math.max(loudest, Math.abs(audio[i]));
                if (hipHipDetector.process(audio, n)) {
                    finish("heard");
                    return;
                }
            }
            // Zero absoluto: o Android entrega silêncio quando outro app ou o botão de privacidade
            // segura o microfone.
            finish("failed",
                    loudest == 0 ? "O microfone está bloqueado ou em uso por outro app."
                                 : "Não ouvi hip hip. Toque no microfone e tente de novo.");
        } catch (IOException | RuntimeException error) {
            Log.e("HurraVoice", "microfone", error);
            finish("failed", "O microfone falhou. Tente de novo.");
        } finally {
            if (microphone != null)
                microphone.release();
        }
    }

    /** Avisa o jogo, a menos que esta escuta já tenha sido cancelada ou trocada por outra. */
    private void finish(String signal, Object... data) {
        Thread own = Thread.currentThread();
        mainHandler.post(() -> {
            if (listener != own)
                return;
            listener = null;
            emitSignal(signal, data);
        });
    }

    @Override
    public void onMainPause() {
        mainHandler.post(() -> {
            unregisterSensor();
            if (listener != null) {
                endListening();
                emitSignal("failed", "Toque no microfone para continuar.");
            }
        });
    }

    @Override
    public void onMainResume() {
        mainHandler.post(this::registerSensor);
    }

    @Override
    public void onMainDestroy() {
        unregisterSensor();
        mainHandler.removeCallbacksAndMessages(null);
        endListening();
    }
}
