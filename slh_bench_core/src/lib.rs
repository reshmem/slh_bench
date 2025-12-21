use getrandom::getrandom;
use slh_dsa::signature::{
    rand_core::{CryptoRng, RngCore},
    Keypair, Signer, Verifier,
};
use slh_dsa::{
    ParameterSet, Shake128f, Shake128s, Shake256f, SignatureLen, SigningKey, SigningKeyLen,
    VerifyingKeyLen,
};
use std::fmt::Write;
use std::time::Instant;

pub fn run_bench() -> String {
    let mut output = String::new();
    writeln!(&mut output, "SLH-DSA iOS Benchmark\n").ok();

    bench_parameter_set::<Shake128f>("SHAKE-128f (fast)", &mut output);
    bench_parameter_set::<Shake128s>("SHAKE-128s (small)", &mut output);
    bench_parameter_set::<Shake256f>("SHAKE-256f", &mut output);

    output
}

fn bench_parameter_set<P>(label: &str, output: &mut String)
where
    P: ParameterSet + SignatureLen + SigningKeyLen + VerifyingKeyLen,
{
    writeln!(output, "=== {label} ===").ok();

    let mut rng = OsEntropy;
    let signing_key = SigningKey::<P>::new(&mut rng);
    let verifying_key = signing_key.verifying_key();

    let sizes = [32usize, 1024, 8192, 65536];

    for size in sizes {
        let message = vec![0x42u8; size];

        let start = Instant::now();
        let sig = signing_key.sign(&message);
        let sign_time = start.elapsed();

        let start = Instant::now();
        verifying_key.verify(&message, &sig).expect("verify failed");
        let verify_time = start.elapsed();

        writeln!(output, "Message size: {size} bytes").ok();
        writeln!(output, "Sign:   {:?}", sign_time).ok();
        writeln!(output, "Verify: {:?}", verify_time).ok();
        writeln!(output, "Sig size: {} bytes\n", sig.to_vec().len()).ok();
    }
}

struct OsEntropy;

impl RngCore for OsEntropy {
    fn next_u32(&mut self) -> u32 {
        let mut bytes = [0u8; 4];
        self.fill_bytes(&mut bytes);
        u32::from_ne_bytes(bytes)
    }

    fn next_u64(&mut self) -> u64 {
        let mut bytes = [0u8; 8];
        self.fill_bytes(&mut bytes);
        u64::from_ne_bytes(bytes)
    }

    fn fill_bytes(&mut self, dest: &mut [u8]) {
        getrandom(dest).expect("os randomness unavailable");
    }
}

impl CryptoRng for OsEntropy {}
