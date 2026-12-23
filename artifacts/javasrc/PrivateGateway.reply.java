    private static void reply(String str, Object obj) throws Exception {
        if (!replies.offer(new JSONObject().put("kind", str).put(b.d, obj).toString())) {
            throw new IllegalStateException("登录界面请求过多，请稍后重试");
        }
    }