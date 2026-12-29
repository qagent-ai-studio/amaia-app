import 'package:amaia/services/support_contact.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  setUp(() => dotenv.loadFromString(envString: '''
CONTACT_PHONE=+56(2)32362906
CONTACT_WHATSAPP=+56999800342
'''));

  test('lee los numeros del .env tal como estan escritos', () {
    final support = SupportContact.fromEnv();

    expect(support.phone, '+56(2)32362906');
    expect(support.whatsApp, '+56999800342');
  });

  test('sin variables no hay contacto', () {
    dotenv.loadFromString(envString: 'VERSION=1.0.0');
    final support = SupportContact.fromEnv();

    expect(support.hasPhone, isFalse);
    expect(support.hasWhatsApp, isFalse);
  });

  test('llama al telefono de soporte', () async {
    final calls = <String>[];
    final support =
        SupportContact.fromEnv(call: (number) async => calls.add(number));

    expect(await support.call(), isTrue);
    expect(calls, ['+56232362906']);
  });

  test('informa si la llamada falla', () async {
    final support = SupportContact.fromEnv(
        call: (_) => Future.error('Permiso no concedido'));

    expect(await support.call(), isFalse);
  });

  test('fuera de Android abre el telefono e informa si el sistema lo rechaza',
      () async {
    final launches = <String>[];
    SupportContact support(bool result) =>
        SupportContact.fromEnv(launch: (uri, _) async {
          launches.add(uri.toString());
          return result;
        });

    expect(await support(true).call(), isTrue);
    expect(await support(false).call(), isFalse);
    expect(launches, ['tel:+56232362906', 'tel:+56232362906']);
  });

  test('abre el chat de WhatsApp fuera de la app con el mensaje escrito',
      () async {
    final launches = <(String, LaunchMode)>[];
    final support = SupportContact.fromEnv(launch: (uri, mode) async {
      launches.add((uri.toString(), mode));
      return true;
    });

    expect(await support.openWhatsApp(), isTrue);
    expect(launches, [
      (
        'https://wa.me/56999800342?text=Hola%2C%20necesito%20ayuda%20con%20AMAIA',
        LaunchMode.externalApplication
      ),
    ]);
    expect(Uri.parse(launches.single.$1).queryParameters['text'],
        'Hola, necesito ayuda con AMAIA');
  });

  test('informa si WhatsApp no se puede abrir', () async {
    final rejected = SupportContact.fromEnv(launch: (_, __) async => false);
    final broken =
        SupportContact.fromEnv(launch: (_, __) => throw Exception('error'));

    expect(await rejected.openWhatsApp(), isFalse);
    expect(await broken.openWhatsApp(), isFalse);
  });
}
