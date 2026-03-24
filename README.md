# GraalVM Web Image – WASM Demo

Demonstrates compiling a Java class to **WebAssembly** using [GraalVM Web Image](https://www.graalvm.org/latest/reference-manual/web-image/)'s `svm-wasm` tool and running it directly in the browser — no JavaScript framework, no Node.js. The Web Image source is available on [GitHub](https://github.com/oracle/graal/tree/master/web-image).

## Prerequisites

| Requirement | Notes |
|---|---|
| [Docker Desktop](https://www.docker.com/products/docker-desktop/) | Required on all platforms. The build scripts start it automatically on macOS/Windows if it is installed but not running. No local Java or GraalVM installation needed. |

Everything else (GraalVM, Binaryen, `native-image`) is baked into the Docker image and downloaded once on the first build.

## Repository Structure

```
.
├── docker/
│   ├── Dockerfile          # Ubuntu 22.04 + GraalVM EA + Binaryen
│   └── compile-wasm.sh     # Container entrypoint: compiles Java → WASM, serves result
├── examples/
│   └── HelloWasm.java      # Java source files (only sources, no build output)
├── dist/                   # Generated output – created on demand, not committed
│   └── HelloWasm/
│       ├── HelloWasm.class
│       ├── hellowasm.js
│       ├── hellowasm.js.wasm
│       └── index.html
├── build.sh                # Build & run script – Linux / macOS
├── build.bat               # Build & run script – Windows (CMD)
└── build.ps1               # Build & run script – Windows (PowerShell)
```

## Quick Start

Run the scripts from the **repository root**. All generated files are written to `dist/<ClassName>/`.

**macOS / Linux**
```bash
./build.sh examples/HelloWasm.java
```

**Windows (CMD)**
```bat
build.bat examples\HelloWasm.java
```

**Windows (PowerShell)**
```powershell
.\build.ps1 examples\HelloWasm.java
```

The scripts also accept paths relative to any working directory:
```bash
cd examples
../build.sh HelloWasm.java
```

Then open **http://localhost:8000** in your browser. Stop the server with `Ctrl+C`.

> On the first run the Docker image is built automatically (~5 min, requires internet access).  
> Subsequent runs reuse the cached image and start in seconds.

## Cleaning Up

### Generated files (`-clean`)

Remove the output for a single example:
```bash
./build.sh -clean examples/HelloWasm.java
```

Remove the entire `dist/` directory:
```bash
./build.sh -clean
```

Clean and immediately rebuild in one step:
```bash
./build.sh -clean examples/HelloWasm.java  # removes dist/HelloWasm/, then rebuilds
```

The `-clean` step never requires Docker and runs instantly.

### Docker image (`-purge`)

Remove the Docker image (~1.5 GB) from your machine:
```bash
./build.sh -purge
```

Remove both the image and all generated files in one command:
```bash
./build.sh -clean -purge
```

After `-purge` the next build will re-download and rebuild the image from scratch.  
`-purge` only removes the `web-image` image; it does not affect any other Docker images on your system.

## How It Works

```
./build.sh examples/HelloWasm.java
│
├─ 1. Check Docker is installed & running (starts Docker Desktop if needed)
├─ 2. Build the Docker image from docker/ (once, then cached)
└─ 3. docker run  ── mounts repo root as /work inside the container
          │
          └─ compile-wasm.sh examples/HelloWasm.java
               ├─ mkdir -p dist/HelloWasm/
               ├─ javac -d dist/HelloWasm/  (GraalVM classpath with svm-wasm.jar)
               ├─ native-image --tool:svm-wasm  →  dist/HelloWasm/hellowasm.{js,wasm}
               ├─ generates dist/HelloWasm/index.html
               └─ jwebserver -p 8000 -d dist/HelloWasm/  (serves to the host browser)
```

## Docker Image Dependencies

| Component | Version |
|---|---|
| Base image | Ubuntu 22.04 |
| GraalVM | Latest JDK 25 EA build (resolved at image build time) |
| Binaryen (`wasm-as`) | Latest release (resolved at image build time) |

## Writing Your Own Example

Any Java class with a `main` method can be compiled to WASM. Use `@JS` to call browser APIs:

```java
import org.graalvm.webimage.api.JS;

public class MyApp {

    @JS("return navigator.userAgent;")
    @JS.Coerce
    private static native String jsUserAgent();

    public static void main(String[] args) {
        System.out.println("UserAgent: " + jsUserAgent());
    }
}
```

Place the file in `examples/` and run:

```bash
./build.sh examples/MyApp.java
```

Output lands in `dist/MyApp/`. To remove it:
```bash
./build.sh -clean examples/MyApp.java
```

## Rebuilding the Docker Image

If you update `docker/Dockerfile` or `docker/compile-wasm.sh`, force a rebuild with:

```bash
./build.sh -purge
./build.sh examples/HelloWasm.java
```


