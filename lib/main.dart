import 'package:flutter/foundation.dart';
import 'package:logger/bootstrap/bootstrap.dart';

void main() {
  // Make zone mismatches fail immediately during development.
  BindingBase.debugZoneErrorsAreFatal = true;

  bootstrap();
}
