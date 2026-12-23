    /* JADX WARN: Code duplicated, block: B:137:0x0234 A[EXC_TOP_SPLITTER, SYNTHETIC] */
    /* JADX WARN: Code duplicated, block: B:162:? A[SYNTHETIC] */
    private void prepare() throws Exception {
        boolean z;
        long j;
        InputStream inputStreamOpen = getAssets().open("private-client/resources.json");
        try {
            ByteArrayOutputStream byteArrayOutputStream = new ByteArrayOutputStream();
            byte[] bArr = new byte[8192];
            do {
                int i = inputStreamOpen.read(bArr);
                if (i >= 0) {
                    byteArrayOutputStream.write(bArr, 0, i);
                } else {
                    byte[] byteArray = byteArrayOutputStream.toByteArray();
                    if (inputStreamOpen != null) {
                        inputStreamOpen.close();
                    }
                    String str = c.i;
                    String strHex = hex(MessageDigest.getInstance(c.i).digest(byteArray));
                    JSONArray jSONArray = new JSONObject(new String(byteArray, StandardCharsets.UTF_8)).getJSONArray("files");
                    File externalFilesDir = getExternalFilesDir(null);
                    if (externalFilesDir == null) {
                        throw new IllegalStateException("private external files unavailable");
                    }
                    File file = new File(externalFilesDir, Device.Platform);
                    if (!file.isDirectory() && !file.mkdirs()) {
                        throw new IllegalStateException("resource directory unavailable");
                    }
                    File file2 = new File(getFilesDir(), "resources-0885.ready");
                    if (file2.length() == 64) {
                        byte[] bArr2 = new byte[64];
                        FileInputStream fileInputStream = new FileInputStream(file2);
                        try {
                            z = fileInputStream.read(bArr2) == 64 && strHex.equals(new String(bArr2, StandardCharsets.US_ASCII));
                            fileInputStream.close();
                        } catch (Throwable th) {
                            try {
                                fileInputStream.close();
                                throw th;
                            } catch (Throwable th2) {
                                th.addSuppressed(th2);
                                throw th;
                            }
                        }
                    } else {
                        z = false;
                    }
                    int i2 = 0;
                    long j2 = 0;
                    long j3 = 0;
                    while (true) {
                        String str2 = "bytes";
                        String str3 = "id";
                        if (i2 < jSONArray.length()) {
                            JSONObject jSONObject = jSONArray.getJSONObject(i2);
                            String string = jSONObject.getString("id");
                            if (!string.matches("[0-9]{1,20}")) {
                                throw new IllegalStateException("resource identity invalid");
                            }
                            long j4 = jSONObject.getLong("bytes");
                            j3 += j4;
                            if (!z || new File(file, string).length() != j4) {
                                j2 += j4;
                            }
                            i2++;
                        } else {
                            if (j2 > 0) {
                                long j5 = j2 + 67108864;
                                if (file.getUsableSpace() < j5) {
                                    throw new IllegalStateException("储存空间不足，请至少预留 " + (j5 / PlaybackStateCompat.ACTION_SET_CAPTIONING_ENABLED) + " MB");
                                }
                            }
                            byte[] bArr3 = new byte[131072];
                            long j6 = 0;
                            int i3 = 0;
                            while (i3 < jSONArray.length()) {
                                JSONObject jSONObject2 = jSONArray.getJSONObject(i3);
                                JSONArray jSONArray2 = jSONArray;
                                String string2 = jSONObject2.getString(str3);
                                String str4 = str;
                                File file3 = new File(file, string2);
                                long j7 = jSONObject2.getLong(str2);
                                if (z && file3.length() == j7) {
                                    j = j6;
                                } else {
                                    File file4 = new File(file, string2 + ".privatepart");
                                    MessageDigest messageDigest = MessageDigest.getInstance(str4);
                                    InputStream inputStreamOpen2 = getAssets().open("private-resources/" + string2);
                                    try {
                                        FileOutputStream fileOutputStream = new FileOutputStream(file4);
                                        long j8 = 0;
                                        while (true) {
                                            try {
                                                int i4 = inputStreamOpen2.read(bArr3);
                                                if (i4 < 0) {
                                                    break;
                                                }
                                                fileOutputStream.write(bArr3, 0, i4);
                                                messageDigest.update(bArr3, 0, i4);
                                                j8 += (long) i4;
                                                j6 = j6;
                                            } catch (Throwable th3) {
                                                try {
                                                    fileOutputStream.close();
                                                    throw th3;
                                                } catch (Throwable th4) {
                                                    th3.addSuppressed(th4);
                                                    throw th3;
                                                }
                                            }
                                            if (inputStreamOpen2 != null) {
                                                throw th;
                                            }
                                            try {
                                                inputStreamOpen2.close();
                                                throw th;
                                            } catch (Throwable th5) {
                                                th.addSuppressed(th5);
                                                throw th;
                                            }
                                        }
                                        j = j6;
                                        fileOutputStream.close();
                                        if (inputStreamOpen2 != null) {
                                            inputStreamOpen2.close();
                                        }
                                        if (j8 != j7 || !hex(messageDigest.digest()).equals(jSONObject2.getString("sha256"))) {
                                            file4.delete();
                                            throw new IllegalStateException("resource integrity mismatch");
                                        }
                                        if (!file4.renameTo(file3)) {
                                            throw new IllegalStateException("resource commit failed");
                                        }
                                    } catch (Throwable th6) {
                                        if (inputStreamOpen2 != null) {
                                            throw th6;
                                        }
                                        inputStreamOpen2.close();
                                        throw th6;
                                    }
                                }
                                j6 = j + j7;
                                final int iMax = (int) ((100 * j6) / Math.max(1L, j3));
                                runOnUiThread(new Runnable() { // from class: org.czymf.privateclient.ResourcePreparationActivity$$ExternalSyntheticLambda3
                                    @Override // java.lang.Runnable
                                    public final void run() {
                                        this.f$0.m16lambda$prepare$0$orgczymfprivateclientResourcePreparationActivity(iMax);
                                    }
                                });
                                i3++;
                                jSONArray = jSONArray2;
                                str = str4;
                                z = z;
                                str2 = str2;
                                str3 = str3;
                                file = file;
                            }
                            FileOutputStream fileOutputStream2 = new FileOutputStream(file2);
                            try {
                                fileOutputStream2.write(strHex.getBytes(StandardCharsets.US_ASCII));
                                fileOutputStream2.close();
                                return;
                            } catch (Throwable th7) {
                                try {
                                    fileOutputStream2.close();
                                    throw th7;
                                } catch (Throwable th8) {
                                    th7.addSuppressed(th8);
                                    throw th7;
                                }
                            }
                        }
                    }
                }
            } while (byteArrayOutputStream.size() <= 262144);
            throw new IllegalStateException("resource manifest too large");
        } catch (Throwable th9) {
            if (inputStreamOpen == null) {
                throw th9;
            }
            try {
                inputStreamOpen.close();
                throw th9;
            } catch (Throwable th10) {
                th9.addSuppressed(th10);
                throw th9;
            }
        }
    }