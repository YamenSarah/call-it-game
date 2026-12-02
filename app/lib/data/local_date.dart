/// `YYYY-MM-DD` for [day] as the device sees it: the form the API takes
/// the player's local date in. The case and the stats must send the same
/// day, or a play made late in the evening is filed under tomorrow (UTC)
/// and the streak misses it.
String localDateParam(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';
