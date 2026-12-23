    public static void report(final String str) {
        status = str;
        long jElapsedRealtime = SystemClock.elapsedRealtime();
        if (jElapsedRealtime - lastToast < 5000) {
            return;
        }
        lastToast = jElapsedRealtime;
        new Handler(Looper.getMainLooper()).post(new Runnable() { // from class: org.czymf.privateclient.PrivateGateway$$ExternalSyntheticLambda1
            @Override // java.lang.Runnable
            public final void run() {
                Toast.makeText(PrivateGateway.application, str, 1).show();
            }
        });
    }