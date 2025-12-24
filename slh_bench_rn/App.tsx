import React, { useMemo, useState } from 'react';
import {
  ActivityIndicator,
  NativeModules,
  Pressable,
  SafeAreaView,
  ScrollView,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import {
  slh_dsa_shake_128f,
  slh_dsa_shake_128s,
  slh_dsa_shake_256f,
} from '@noble/post-quantum/slh-dsa.js';

type RustBenchModule = {
  runBench: () => Promise<string>;
};

const { RustBench } = NativeModules as { RustBench?: RustBenchModule };

type BenchKind = 'rust' | 'ts';

type SlhDsaAlgo = {
  keygen: () => { publicKey: Uint8Array; secretKey: Uint8Array };
  sign: (msg: Uint8Array, secretKey: Uint8Array) => Uint8Array;
  verify: (sig: Uint8Array, msg: Uint8Array, publicKey: Uint8Array) => boolean;
};

const PARAMETER_SETS: Array<{ label: string; algo: SlhDsaAlgo }> = [
  { label: 'SHAKE-128f (fast)', algo: slh_dsa_shake_128f },
  { label: 'SHAKE-128s (small)', algo: slh_dsa_shake_128s },
  { label: 'SHAKE-256f', algo: slh_dsa_shake_256f },
];

const MESSAGE_SIZES = [32, 1024, 8192, 65536];

const formatDuration = (ms: number) => {
  if (ms >= 1000) {
    return `${(ms / 1000).toFixed(3)}s`;
  }
  return `${ms.toFixed(3)}ms`;
};

const yieldToEventLoop = () =>
  new Promise<void>(resolve => setTimeout(resolve, 0));

const runTsBench = async (onUpdate?: (text: string) => void) => {
  let output = 'SLH-DSA TypeScript Benchmark\n\n';
  onUpdate?.(output);

  for (const { label, algo } of PARAMETER_SETS) {
    output += `=== ${label} ===\n`;
    onUpdate?.(output);
    const keys = algo.keygen();
    await yieldToEventLoop();

    for (const size of MESSAGE_SIZES) {
      const message = new Uint8Array(size);
      message.fill(0x42);

      const signStart = Date.now();
      const sig = algo.sign(message, keys.secretKey);
      const signMs = Date.now() - signStart;

      const verifyStart = Date.now();
      const ok = algo.verify(sig, message, keys.publicKey);
      const verifyMs = Date.now() - verifyStart;

      if (!ok) {
        throw new Error('verify failed');
      }

      output += `Message size: ${size} bytes\n`;
      output += `Sign:   ${formatDuration(signMs)}\n`;
      output += `Verify: ${formatDuration(verifyMs)}\n`;
      output += `Sig size: ${sig.length} bytes\n\n`;
      onUpdate?.(output);
      await yieldToEventLoop();
    }
  }

  return output;
};

function App() {
  const [benchKind, setBenchKind] = useState<BenchKind>('rust');
  const [output, setOutput] = useState(
    'Tap "Run" to execute the selected benchmark.',
  );
  const [running, setRunning] = useState(false);
  const benchLabel = useMemo(
    () => (benchKind === 'rust' ? 'Rust core' : 'TypeScript'),
    [benchKind],
  );

  const runBench = async () => {
    setRunning(true);
    setOutput(`Running ${benchLabel} benches...`);
    try {
      let result: string;
      if (benchKind === 'rust') {
        if (!RustBench) {
          throw new Error('RustBench native module is not available.');
        }
        result = await RustBench.runBench();
      } else {
        setOutput(
          'Running TypeScript benches...\n(This is slow and can take a few minutes.)\n',
        );
        result = await runTsBench(setOutput);
      }
      setOutput(result);
    } catch (err) {
      const message =
        err instanceof Error ? err.message : 'Unknown bench error';
      setOutput(`Bench failed: ${message}`);
    } finally {
      setRunning(false);
    }
  };

  return (
    <SafeAreaView style={styles.safeArea}>
      <View style={styles.header}>
        <Text style={styles.title}>slh_bench</Text>
        <Text style={styles.subtitle}>React Native benchmarks</Text>
      </View>
      <View style={styles.modeRow}>
        <Pressable
          style={[
            styles.modeButton,
            benchKind === 'rust' && styles.modeButtonActive,
          ]}
          onPress={() => setBenchKind('rust')}
          disabled={running}
        >
          <Text
            style={[
              styles.modeButtonText,
              benchKind === 'rust' && styles.modeButtonTextActive,
            ]}
          >
            Rust core
          </Text>
        </Pressable>
        <Pressable
          style={[
            styles.modeButton,
            benchKind === 'ts' && styles.modeButtonActive,
          ]}
          onPress={() => setBenchKind('ts')}
          disabled={running}
        >
          <Text
            style={[
              styles.modeButtonText,
              benchKind === 'ts' && styles.modeButtonTextActive,
            ]}
          >
            TypeScript
          </Text>
        </Pressable>
      </View>
      <Pressable
        style={({ pressed }) => [
          styles.button,
          pressed && styles.buttonPressed,
        ]}
        onPress={runBench}
        disabled={running}
      >
        <Text style={styles.buttonText}>
          {running ? 'Running…' : `Run ${benchLabel}`}
        </Text>
      </Pressable>
      {running && (
        <View style={styles.spinnerRow}>
          <ActivityIndicator size="small" />
          <Text style={styles.spinnerText}>
            Executing {benchLabel} benchmarks
          </Text>
        </View>
      )}
      <ScrollView style={styles.output} contentContainerStyle={styles.outputPad}>
        <Text style={styles.outputText}>{output}</Text>
      </ScrollView>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  safeArea: {
    flex: 1,
    backgroundColor: '#0f172a',
    padding: 16,
  },
  header: {
    marginBottom: 16,
  },
  title: {
    color: '#f8fafc',
    fontSize: 28,
    fontWeight: '700',
  },
  subtitle: {
    color: '#94a3b8',
    marginTop: 4,
  },
  button: {
    backgroundColor: '#38bdf8',
    borderRadius: 10,
    paddingVertical: 12,
    alignItems: 'center',
    marginBottom: 12,
  },
  buttonPressed: {
    opacity: 0.8,
  },
  buttonText: {
    color: '#0f172a',
    fontWeight: '700',
  },
  modeRow: {
    flexDirection: 'row',
    gap: 12,
    marginBottom: 12,
  },
  modeButton: {
    flex: 1,
    borderColor: '#334155',
    borderWidth: 1,
    borderRadius: 10,
    paddingVertical: 10,
    alignItems: 'center',
    backgroundColor: '#111827',
  },
  modeButtonActive: {
    borderColor: '#38bdf8',
    backgroundColor: '#0b1220',
  },
  modeButtonText: {
    color: '#cbd5f5',
    fontWeight: '600',
  },
  modeButtonTextActive: {
    color: '#7dd3fc',
  },
  spinnerRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    marginBottom: 12,
  },
  spinnerText: {
    color: '#cbd5f5',
  },
  output: {
    flex: 1,
    backgroundColor: '#111827',
    borderRadius: 12,
  },
  outputPad: {
    padding: 12,
  },
  outputText: {
    color: '#e2e8f0',
    fontFamily: 'Menlo',
    fontSize: 12,
  },
});

export default App;
