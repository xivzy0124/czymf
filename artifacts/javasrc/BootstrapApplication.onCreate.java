/* JADX INFO: loaded from: classes7.dex */
public final class BootstrapApplication extends HeroUGameApplication {
    @Override // com.hero.sm.HeroUGameApplication, com.herosdk.SdkApplication, com.ultrasdk.SdkApplication, android.app.Application
    public void onCreate() {
        BootDiagnostics.install(this);
        BootDiagnostics.stage("private-gateway-install");
        PrivateGateway.install(this);
        BootDiagnostics.stage("native-bridge-load");
        System.loadLibrary("privatebridge");
        BootDiagnostics.stage("native-bridge-loaded");
        super.onCreate();
        BootDiagnostics.stage("application-ready");
    }