    @Override // android.app.Activity
    public void onCreate(Bundle bundle) {
        super.onCreate(bundle);
        LinearLayout linearLayout = new LinearLayout(this);
        linearLayout.setOrientation(1);
        linearLayout.setGravity(17);
        linearLayout.setPadding(60, 40, 60, 40);
        linearLayout.setBackgroundColor(-15189163);
        TextView textView = new TextView(this);
        this.status = textView;
        textView.setTextColor(-1);
        this.status.setTextSize(20.0f);
        this.status.setText("正在准备游戏资源");
        linearLayout.addView(this.status);
        ProgressBar progressBar = new ProgressBar(this, null, R.attr.progressBarStyleHorizontal);
        this.progress = progressBar;
        progressBar.setMax(100);
        linearLayout.addView(this.progress, new LinearLayout.LayoutParams(-1, -2));
        setContentView(linearLayout);
        new Thread(new Runnable() { // from class: org.czymf.privateclient.ResourcePreparationActivity$$ExternalSyntheticLambda2
            @Override // java.lang.Runnable
            public final void run() {
                this.f$0.m13lambda$onCreate$0$orgczymfprivateclientResourcePreparationActivity();
            }
        }, "PrivateResourcePreparation").start();
    }