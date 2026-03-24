import org.graalvm.webimage.api.JS;

public class HelloWasm {

    // Fetches current date/time string from the browser's JavaScript engine
    @JS("return new Date().toLocaleString();")
    @JS.Coerce
    private static native String jsNow();

    // Fetches timezone from the browser
    @JS("return Intl.DateTimeFormat().resolvedOptions().timeZone;")
    @JS.Coerce
    private static native String jsTimeZone();

    public static void main(String[] args) {
        printHeader();
        printDateTime();
        printStats();
    }

    static void printHeader() {
        System.out.println("╔══════════════════════════════════════╗");
        System.out.println("║   GraalVM Web Image  —  WASM Demo    ║");
        System.out.println("║   Running as WebAssembly in Browser  ║");
        System.out.println("╚══════════════════════════════════════╝");
        System.out.println();
    }

    static void printDateTime() {
        System.out.println("  Date/Time : " + jsNow());
        System.out.println("  Timezone  : " + jsTimeZone());
        System.out.println();
    }

    static void printStats() {
        Runtime rt = Runtime.getRuntime();
        long totalMem = rt.totalMemory() / 1024;
        long freeMem  = rt.freeMemory()  / 1024;
        long usedMem  = totalMem - freeMem;
        System.out.println("  Memory (KB):");
        System.out.println("    Total : " + totalMem);
        System.out.println("    Used  : " + usedMem);
        System.out.println("    Free  : " + freeMem);
        System.out.println();
        System.out.println("  Java version : " + System.getProperty("java.version", "n/a"));
        System.out.println("  Full version : " + System.getProperty("java.runtime.version", "n/a"));
        System.out.println("  GraalVM      : " + System.getProperty("java.vendor.version",  "n/a"));
        System.out.println("  VM           : " + System.getProperty("java.vm.name", "n/a") + " (" + System.getProperty("java.vm.vendor", "n/a") + ")");
    }
}