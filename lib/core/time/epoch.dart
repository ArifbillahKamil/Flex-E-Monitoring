DateTime fromEpochMilliseconds(int value) =>
    DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);

DateTime fromEpochSeconds(int value) => fromEpochMilliseconds(value * 1000);

int toEpochSeconds(DateTime value) => value.millisecondsSinceEpoch ~/ 1000;
