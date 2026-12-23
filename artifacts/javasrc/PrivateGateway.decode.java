    private static JSONObject decode(byte[] bArr, String str) throws Exception {
        Object objValueOf;
        JSONObject jSONObject = schema.getJSONObject(str);
        JSONObject jSONObject2 = new JSONObject();
        Wire wire = new Wire(bArr);
        while (wire.position < bArr.length) {
            long jInteger = wire.integer();
            int i = (int) (jInteger & 7);
            JSONObject jSONObjectOptJSONObject = jSONObject.optJSONObject(String.valueOf((int) (jInteger >>> 3)));
            if (i == 0) {
                objValueOf = Long.valueOf(wire.integer());
            } else if (i == 2) {
                objValueOf = wire.bytes();
            } else if (i == 1 || i == 5) {
                int i2 = i != 1 ? 4 : 8;
                if (wire.position + i2 > bArr.length) {
                    throw new IllegalArgumentException("登录凭据字段截断");
                }
                wire.position += i2;
            } else {
                throw new IllegalArgumentException("登录凭据字段类型无效");
            }
            if (jSONObjectOptJSONObject != null) {
                int i3 = jSONObjectOptJSONObject.getInt("type");
                if (i3 == 9 && i == 2) {
                    objValueOf = new String((byte[]) objValueOf, StandardCharsets.UTF_8);
                } else if (i3 == 11 && i == 2) {
                    objValueOf = decode((byte[]) objValueOf, jSONObjectOptJSONObject.getString("reference"));
                } else if (i3 == 8 && i == 0) {
                    objValueOf = Boolean.valueOf(((Long) objValueOf).longValue() != 0);
                } else if (i != 0) {
                    throw new IllegalArgumentException("登录凭据字段与配置不一致");
                }
                String string = jSONObjectOptJSONObject.getString(c.e);
                if (jSONObjectOptJSONObject.optBoolean("repeated")) {
                    JSONArray jSONArrayOptJSONArray = jSONObject2.optJSONArray(string);
                    if (jSONArrayOptJSONArray == null) {
                        jSONArrayOptJSONArray = new JSONArray();
                        jSONObject2.put(string, jSONArrayOptJSONArray);
                    }
                    jSONArrayOptJSONArray.put(objValueOf);
                } else {
                    if (jSONObject2.has(string)) {
                        throw new IllegalArgumentException("登录凭据重复字段");
                    }
                    jSONObject2.put(string, objValueOf);
                }
            } else {
                continue;
            }
        }
        return jSONObject2;
    }