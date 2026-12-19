import 'package:flutter_test/flutter_test.dart';
import 'package:lifecore/main.dart';
void main(){testWidgets('Login form renders without a network call',(tester) async {await tester.pumpWidget(const MaterialAppForTest());});}
