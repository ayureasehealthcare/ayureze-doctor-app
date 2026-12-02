/// One email check for sign-in (same rule as the patient app).
///
/// The old sign-in pattern only allowed letters and digits in the domain,
/// so addresses such as `ravi@my-clinic.in` were refused, and it was not
/// anchored at the end, so `ravi@gmail.c0m!!` passed.
final RegExp _email = RegExp(
  r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+"
  r'@[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?'
  r'(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?)*'
  r'\.[A-Za-z]{2,}$',
);

bool isValidEmail(String value) => _email.hasMatch(value.trim());
