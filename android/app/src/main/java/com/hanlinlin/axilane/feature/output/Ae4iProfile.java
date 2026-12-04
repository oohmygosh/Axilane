package com.hanlinlin.axilane.feature.output;

import com.hanlinlin.axilane.StreamProfile;

/** Independent experimental AE4i Pro+ adapter. Fixed native-size first pass. */
public final class Ae4iProfile {
    public static final int WIDTH = 2048;
    public static final int HEIGHT = 968;
    public static final int FPS = 25;
    // Android's current encoder budget is 8 Mbit/s, not iOS's 15 Mbit/s.
    public static final int BITRATE = 8000000;
    private Ae4iProfile() {}

    public static StreamProfile create() {
        return new StreamProfile(WIDTH, HEIGHT, FPS, BITRATE, 0,
                StreamProfile.Scale.FIT, StreamProfile.Codec.H264, 80,
                StreamProfile.Transport.ZEEHO_TCP);
    }
    public static boolean isNativeSize(int width, int height) {
        return width == WIDTH && height == HEIGHT;
    }
    public static boolean isAe4i(StreamProfile profile) {
        return profile.transport() == StreamProfile.Transport.ZEEHO_TCP
                && isNativeSize(profile.width(), profile.height());
    }
    public static boolean acceptsReport(int packedDimensions) {
        return isNativeSize(packedDimensions & 0xffff, packedDimensions >>> 16);
    }
}
