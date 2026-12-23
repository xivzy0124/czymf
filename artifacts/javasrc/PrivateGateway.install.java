    /* JADX WARN: Code duplicated, block: B:38:0x004d A[EXC_TOP_SPLITTER, SYNTHETIC] */
    public static void install(Application application2) {
        application = application2;
        ResourceDiagnostics.install(application2);
        try {
            schema = new JSONObject(GeneratedConfig.WEB_SCHEMA);
            File file = new File(application2.getFilesDir(), "pvp_sword_mask.png");
            try {
                InputStream inputStreamOpen = application2.getAssets().open("private-client/pvp_sword_mask.png");
                try {
                    FileOutputStream fileOutputStream = new FileOutputStream(file);
                    try {
                        byte[] bArr = new byte[4096];
                        while (true) {
                            int i = inputStreamOpen.read(bArr);
                            if (i < 0) {
                                break;
                            } else {
                                fileOutputStream.write(bArr, 0, i);
                            }
                            if (inputStreamOpen != null) {
                                try {
                                    inputStreamOpen.close();
                                } catch (Throwable th) {
                                    th.addSuppressed(th);
                                }
                            }
                            throw th;
                        }
                        fileOutputStream.close();
                        if (inputStreamOpen != null) {
                            inputStreamOpen.close();
                        }
                    } catch (Throwable th2) {
                        try {
                            fileOutputStream.close();
                        } catch (Throwable th3) {
                            th2.addSuppressed(th3);
                        }
                        throw th2;
                    }
                } catch (Throwable th4) {
                    if (inputStreamOpen != null) {
                        inputStreamOpen.close();
                    }
                    throw th4;
                }
            } catch (IOException e) {
                throw new IllegalStateException("客户端资源不完整", e);
            }
        } catch (Exception e2) {
            throw new IllegalStateException("登录字段配置损坏", e2);
        }
    }