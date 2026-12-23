    private static void showServers() throws Exception {
        JSONArray jSONArray = post("/auth/servers", new JSONObject(), true).getJSONArray("servers");
        if (jSONArray.length() > 32) {
            throw new IllegalStateException("服务器列表无效");
        }
        if (jSONArray.length() > 0) {
            serverName = jSONArray.getJSONObject(0).getString(c.e);
        }
        reply("servers", new JSONObject().put(EventConstant.ThirdType.ACCOUNT, account).put("servers", jSONArray));
    }