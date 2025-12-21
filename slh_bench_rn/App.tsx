import React, { useState } from 'react';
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

type RustBenchModule = {
  runBench: () => Promise<string>;
};

const { RustBench } = NativeModules as { RustBench?: RustBenchModule };

function App() {
  const [output, setOutput] = useState(
    'Tap "Run Benches" to execute the Rust core.',
  );
  const [running, setRunning] = useState(false);

  const runBench = async () => {
    if (!RustBench) {
      setOutput('RustBench native module is not available.');
      return;
    }

    setRunning(true);
    setOutput('Running benches...');
    try {
      const result = await RustBench.runBench();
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
        <Text style={styles.subtitle}>React Native + Rust core</Text>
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
          {running ? 'Running…' : 'Run Benches'}
        </Text>
      </Pressable>
      {running && (
        <View style={styles.spinnerRow}>
          <ActivityIndicator size="small" />
          <Text style={styles.spinnerText}>Executing Rust benchmarks</Text>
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
