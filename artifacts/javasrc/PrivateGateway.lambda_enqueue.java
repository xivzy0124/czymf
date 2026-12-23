    static /* synthetic */ void lambda$enqueue$0(String str, String str2, String str3, String str4) {
        String str5 = n3.f;
        try {
            if (!str.equals(n3.f) && !str.equals(ToygerFaceService.TOYGER_ACTION_REGISTER)) {
                if (!str.equals("connect") && !str.equals("resume-transport")) {
                    if (str.equals("servers")) {
                        showServers();
                        return;
                    }
                    if (str.equals("logout")) {
                        try {
                            if (!session.isEmpty()) {
                                post("/auth/logout", new JSONObject(), true);
                            }
                        } catch (Exception unused) {
                            BootDiagnostics.stage("remote-logout-unavailable");
                        }
                        session = "";
                        account = "";
                        reply(n3.f, JSONObject.NULL);
                        return;
                    }
                    if (!str.equals("return-login") && !str.equals("return-lobby") && !str.equals("recover-login")) {
                        if (!str.equals("open-login")) {
                            throw new IllegalArgumentException("尚未识别的登录界面操作");
                        }
                        reply(n3.f, JSONObject.NULL);
                        return;
                    }
                    if (str.equals("return-lobby")) {
                        str5 = "lobby";
                    }
                    reply("return", str5);
                    return;
                }
                if (!str2.isEmpty()) {
                    selectedRealm = Integer.parseInt(str2);
                }
                connect();
                return;
            }
            JSONObject jSONObjectPost = post("/auth/" + str, new JSONObject().put(EventConstant.ThirdType.ACCOUNT, str2).put("password", str3).put("confirm_password", str4), false);
            session = jSONObjectPost.getString("session");
            account = jSONObjectPost.getString(EventConstant.ThirdType.ACCOUNT);
            if (session.length() != 64) {
                throw new IllegalStateException("登录响应无效");
            }
            showServers();
        } catch (Exception e) {
            String message = e.getMessage();
            if (message == null || message.length() > 180 || message.contains(a.s)) {
                message = "连接失败，请检查 Tailscale 与服务器状态";
            }
            try {
                reply(r7.c, message);
            } catch (Exception unused2) {
                report("登录请求过多，请稍后重试");
            }
        }
    }