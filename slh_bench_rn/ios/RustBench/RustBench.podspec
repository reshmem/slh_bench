Pod::Spec.new do |s|
  s.name         = "RustBench"
  s.version      = "0.1.0"
  s.summary      = "Rust-backed SLH-DSA benchmarks for React Native."
  s.description  = "Native module that runs the slh_bench Rust core and returns text output."
  s.homepage     = "https://example.invalid"
  s.license      = { :type => "MIT" }
  s.author       = { "slh_bench" => "dev@example.invalid" }
  s.platforms    = { :ios => "17.5" }

  s.source       = { :path => "." }
  s.source_files = "RustBenchModule.m"
  s.public_header_files = "slh_bench_ffi.h"
  s.vendored_frameworks = "SlhBenchRust.xcframework"

  s.dependency "React-Core"
end
