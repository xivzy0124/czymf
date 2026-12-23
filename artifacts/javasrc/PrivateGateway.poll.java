    public static String poll() {
        String strPoll = replies.poll();
        return strPoll == null ? "" : strPoll;
    }