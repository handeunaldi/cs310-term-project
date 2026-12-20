String jsonString(Object? value, [String fallback = '']) =>
    value is String ? value : fallback;
