    private static void connect() throws Exception {
        int i = selectedRealm;
        if (i != 1 && i != 2) {
            throw new IllegalStateException("请选择有效区服");
        }
        JSONObject jSONObjectPost = post("/auth/connect", new JSONObject().put("server_id", selectedRealm), true);
        JSONObject jSONObjectDecode = decode(Base64.decode(jSONObjectPost.getString("webpb_base64"), 0), "webPB_GameServerLogin");
        if (!jSONObjectDecode.getString("serverIP").equals(jSONObjectPost.getString("serverIP")) || jSONObjectDecode.getInt("port") != jSONObjectPost.getInt("port") || jSONObjectDecode.getInt("status") != 1) {
            throw new IllegalStateException("服务器地址校验失败");
        }
        if (GeneratedConfig.SERVER_HOST.equals(jSONObjectDecode.getString("serverIP"))) {
            if (jSONObjectPost.getInt("port") == (selectedRealm == 1 ? GeneratedConfig.GAME_PORT : 25199) && jSONObjectPost.getInt("server_id") == selectedRealm) {
                String string = jSONObjectPost.getString("http_api_url");
                StringBuilder sb = new StringBuilder("http://10.126.126.1:");
                sb.append(selectedRealm == 1 ? 25100 : 25200);
                if (string.equals(sb.toString())) {
                    JSONArray jSONArrayOptJSONArray = jSONObjectDecode.optJSONArray("buildingServers");
                    if (jSONArrayOptJSONArray == null || jSONArrayOptJSONArray.length() < 1) {
                        throw new IllegalStateException("登录响应缺少建筑服务器地址");
                    }
                    serverName = jSONObjectPost.getString("server_name");
                    reply("transport", new JSONObject().put("server_id", selectedRealm).put(EventConstant.ThirdType.ACCOUNT, jSONObjectPost.getString(EventConstant.ThirdType.ACCOUNT)).put("uid", jSONObjectPost.getLong("uid")).put("password", jSONObjectDecode.getString("password")).put("server_ip", jSONObjectDecode.getString("serverIP")).put("server_port", jSONObjectDecode.getInt("port")).put("server_time", jSONObjectDecode.getLong("serverTime")).put("server_name", serverName).put("session_token", jSONObjectPost.optString("session_token", session)).put("http_api_url", jSONObjectPost.getString("http_api_url")).put("building_servers", jSONArrayOptJSONArray).put("resource_cooldowns", jSONObjectPost.optJSONArray("resource_cooldowns") == null ? new JSONArray() : jSONObjectPost.getJSONArray("resource_cooldowns")));
                    return;
                }
            }
        }
        throw new IllegalStateException("此安装包的服务器地址已变更，请更新安装包");
    }