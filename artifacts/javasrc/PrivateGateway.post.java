    private static JSONObject post(String str, JSONObject jSONObject, boolean z) throws Exception {
        HttpURLConnection httpURLConnection = (HttpURLConnection) new URL(GeneratedConfig.HTTP_ORIGIN + str).openConnection();
        httpURLConnection.setInstanceFollowRedirects(false);
        httpURLConnection.setConnectTimeout(15000);
        httpURLConnection.setReadTimeout(30000);
        httpURLConnection.setRequestMethod("POST");
        httpURLConnection.setDoOutput(true);
        httpURLConnection.setRequestProperty(HttpHeaderParser.HEADER_CONTENT_TYPE, "application/json; charset=utf-8");
        httpURLConnection.setRequestProperty("Cache-Control", "no-store");
        if (z) {
            if (session.isEmpty()) {
                throw new IllegalStateException("请重新登录");
            }
            httpURLConnection.setRequestProperty("Authorization", "Bearer " + session);
        }
        byte[] bytes = jSONObject.toString().getBytes(StandardCharsets.UTF_8);
        if (bytes.length > 8192) {
            throw new IllegalArgumentException("登录输入过长");
        }
        try {
            httpURLConnection.setFixedLengthStreamingMode(bytes.length);
            OutputStream outputStream = httpURLConnection.getOutputStream();
            try {
                outputStream.write(bytes);
                if (outputStream != null) {
                    outputStream.close();
                }
                int responseCode = httpURLConnection.getResponseCode();
                if (responseCode >= 200 && responseCode < 300) {
                    ByteArrayOutputStream byteArrayOutputStream = new ByteArrayOutputStream();
                    InputStream inputStream = httpURLConnection.getInputStream();
                    try {
                        byte[] bArr = new byte[4096];
                        do {
                            int i = inputStream.read(bArr);
                            if (i < 0) {
                                if (inputStream != null) {
                                    inputStream.close();
                                }
                                JSONObject jSONObject2 = new JSONObject(new String(byteArrayOutputStream.toByteArray(), StandardCharsets.UTF_8));
                                httpURLConnection.disconnect();
                                return jSONObject2;
                            }
                            byteArrayOutputStream.write(bArr, 0, i);
                            httpURLConnection.disconnect();
                            throw th;
                        } while (byteArrayOutputStream.size() <= 2097152);
                        throw new IllegalStateException("登录响应过大");
                    } catch (Throwable th) {
                        if (inputStream != null) {
                            try {
                                inputStream.close();
                            } catch (Throwable th2) {
                                th.addSuppressed(th2);
                            }
                        }
                        throw th;
                    }
                }
                if (responseCode == 401) {
                    throw new IllegalStateException("账号密码错误或登录已失效");
                }
                if (responseCode == 409) {
                    throw new IllegalStateException("账号已存在");
                }
                if (responseCode == 503) {
                    throw new IllegalStateException("服务器维护中或暂时繁忙");
                }
                throw new IllegalStateException("服务请求失败（" + responseCode + "）");
            } catch (Throwable th3) {
                if (outputStream != null) {
                    try {
                        outputStream.close();
                    } catch (Throwable th4) {
                        th3.addSuppressed(th4);
                    }
                }
                throw th3;
            }
        } catch (Throwable th5) {
            httpURLConnection.disconnect();
            throw th5;
        }
    }