if (motion) {
    var _v = telegram_motion_get(TELEGRAM_ACCELEROMETER);
    if (_v != undefined) tilt = [clamp(_v[0] / 9.8, -1, 1), clamp(_v[1] / 9.8, -1, 1)];
}
