const _atom = r"[A-Za-z0-9!#$%&'*+/=?^_\x60{|}~-]+";
const _label = r'[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?';
final _email = RegExp('^$_atom(?:\\.$_atom)*@$_label(?:\\.$_label)+\$');

bool isRegistrationEmail(String value) =>
    value.length <= 254 && value.indexOf('@') <= 64 && _email.hasMatch(value);
