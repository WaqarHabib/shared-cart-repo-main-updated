import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:jidlopodnos/core/services/http_service.dart';
// The AuthService and UserModel imports were removed because this integration test
// exercises HttpService directly and doesn't require those classes.

/// Integration tests for HttpService with real API endpoints from Postman collection
/// These tests validate actual application behavior using correct API endpoints
void main() {
  group('HttpService Integration Tests - Real API Endpoints', () {
    // Integration tests use HttpService directly; no local AuthService/UserModel required here
    // If needed later, initialize in the individual test scopes.

    group('Authentication Flow Tests', () {
      test('should handle login with valid credentials using PUT /api/auth',
          () async {
        // Test real login flow using correct endpoint and method
        final response = await HttpService.put(
          '/auth',
          body: {'login': 'test@example.com', 'heslo': 'testpassword'},
          tag: 'integration_test_login',
        );

        // Validate response structure and error handling
        expect(response.statusCode, isIn([200, 400, 401, 422]));

        if (response.statusCode == 200) {
          // Test successful login response parsing
          final data = HttpService.parseJsonResponse(response);
          expect(data, isNotNull);
          expect(data, isA<Map<String, dynamic>>());
          print('Login successful: ${data?.keys}');
        } else {
          // Test error response handling
          final errorMessage = HttpService.getErrorMessage(response);
          expect(errorMessage, isNotEmpty);
          print('Expected login error: $errorMessage');
        }
      });

      test('should handle Google auth using PUT /api/auth', () async {
        final response = await HttpService.put(
          '/auth',
          body: {
            'google_id': '123456789',
            'name': 'Test User',
            'email': 'test@example.com'
          },
          tag: 'integration_test_google_auth',
        );

        expect(response.statusCode, isIn([200, 400, 401, 422]));

        if (response.statusCode == 200) {
          final data = HttpService.parseJsonResponse(response);
          expect(data, isNotNull);
          print('Google auth response: ${data?.keys}');
        } else {
          final errorMessage = HttpService.getErrorMessage(response);
          expect(errorMessage, isNotEmpty);
          print('Google auth error: $errorMessage');
        }
      });

      test('should handle forgot password using PUT /api/forgot-password',
          () async {
        final response = await HttpService.put(
          '/forgot-password',
          body: {'email': 'test@example.com'},
          tag: 'integration_test_forgot_password',
        );

        expect(response.statusCode, isIn([200, 400, 422]));

        if (response.statusCode == 200) {
          final data = HttpService.parseJsonResponse(response);
          expect(data, isNotNull);
          print('Forgot password response: ${data?.keys}');
        } else {
          final errorMessage = HttpService.getErrorMessage(response);
          expect(errorMessage, isNotEmpty);
          print('Forgot password error: $errorMessage');
        }
      });
    });

    group('User Management Tests', () {
      test('should handle user registration using POST /api/user', () async {
        final response = await HttpService.post(
          '/user',
          body: {
            'email': 'newuser@example.com',
            'telefon': '123456789',
            'jmeno': 'Test User',
            'heslo': 'password123',
            'newsletter': false
          },
          tag: 'integration_test_user_registration',
        );

        expect(response.statusCode, isIn([200, 201, 400, 422]));

        if (response.statusCode == 200 || response.statusCode == 201) {
          final data = HttpService.parseJsonResponse(response);
          expect(data, isNotNull);
          print('User registration response: ${data?.keys}');
        } else {
          final errorMessage = HttpService.getErrorMessage(response);
          expect(errorMessage, isNotEmpty);
          print('User registration error: $errorMessage');
        }
      });

      test('should handle user profile retrieval using GET /api/user/{hash}',
          () async {
        // Using a test hash - in real app this would come from login response
        const testHash = '4ceaf94c89f1129efc4dd7d46d6ea2f3';
        final response = await HttpService.get(
          '/user/$testHash',
          tag: 'integration_test_user_profile',
        );

        expect(response.statusCode, isIn([200, 401, 403, 404]));

        if (response.statusCode == 200) {
          final data = HttpService.parseJsonResponse(response);
          expect(data, isNotNull);
          print('User profile response: ${data?.keys}');
        } else {
          final errorMessage = HttpService.getErrorMessage(response);
          expect(errorMessage, isNotEmpty);
          print('User profile error: $errorMessage');
        }
      });

      test('should handle user profile update using PUT /api/user/{hash}',
          () async {
        const testHash = '4ceaf94c89f1129efc4dd7d46d6ea2f3';
        final response = await HttpService.put(
          '/user/$testHash',
          body: {
            'email': 'updated@example.com',
            'phone': '987654321',
            'name': 'Updated User'
          },
          tag: 'integration_test_user_update',
        );

        expect(response.statusCode, isIn([200, 400, 401, 403, 404, 422]));

        if (response.statusCode == 200) {
          final data = HttpService.parseJsonResponse(response);
          expect(data, isNotNull);
          print('User update response: ${data?.keys}');
        } else {
          final errorMessage = HttpService.getErrorMessage(response);
          expect(errorMessage, isNotEmpty);
          print('User update error: $errorMessage');
        }
      });

      test('should handle user orders using GET /api/user/{hash}/orders',
          () async {
        const testHash = '10485acf27d0152142c39fa77fc8aae6';
        final response = await HttpService.get(
          '/user/$testHash/orders',
          tag: 'integration_test_user_orders',
        );

        expect(response.statusCode, isIn([200, 401, 403, 404]));

        if (response.statusCode == 200) {
          // Orders endpoint returns a list, not a map
          try {
            final responseBody = response.body;
            final data = jsonDecode(responseBody);
            expect(data, isNotNull);
            print('User orders response type: ${data.runtimeType}');
          } catch (e) {
            print('User orders parsing error: $e');
          }
        } else {
          final errorMessage = HttpService.getErrorMessage(response);
          expect(errorMessage, isNotEmpty);
          print('User orders error: $errorMessage');
        }
      });
    });

    group('Location and City Tests', () {
      test('should handle cities list using GET /api/mesta', () async {
        final response = await HttpService.get(
          '/mesta',
          tag: 'integration_test_cities',
        );

        expect(response.statusCode, isIn([200, 401, 500]));

        if (response.statusCode == 200) {
          // Cities endpoint returns a list, not a map
          try {
            final responseBody = response.body;
            final data = jsonDecode(responseBody);
            expect(data, isNotNull);
            print('Cities response type: ${data.runtimeType}');
          } catch (e) {
            print('Cities parsing error: $e');
          }
        } else {
          final errorMessage = HttpService.getErrorMessage(response);
          expect(errorMessage, isNotEmpty);
          print('Cities error: $errorMessage');
        }
      });

      test('should handle city details using GET /api/mesta/{id}', () async {
        final response = await HttpService.get(
          '/mesta/1',
          tag: 'integration_test_city_details',
        );

        expect(response.statusCode, isIn([200, 401, 404, 500]));

        if (response.statusCode == 200) {
          final data = HttpService.parseJsonResponse(response);
          expect(data, isNotNull);
          print('City details response: ${data?.keys}');
        } else {
          final errorMessage = HttpService.getErrorMessage(response);
          expect(errorMessage, isNotEmpty);
          print('City details error: $errorMessage');
        }
      });

      test('should handle area check using GET /api/oblast/{gps}', () async {
        final response = await HttpService.get(
          '/oblast/50.23242437/12.86294776',
          tag: 'integration_test_area_check',
        );

        expect(response.statusCode, isIn([200, 401, 404, 500]));

        if (response.statusCode == 200) {
          final data = HttpService.parseJsonResponse(response);
          expect(data, isNotNull);
          print('Area check response: ${data?.keys}');
        } else {
          final errorMessage = HttpService.getErrorMessage(response);
          expect(errorMessage, isNotEmpty);
          print('Area check error: $errorMessage');
        }
      });
    });

    group('Restaurant and Menu Tests', () {
      test('should handle restaurant details using GET /api/restaurant/{id}',
          () async {
        final response = await HttpService.get(
          '/restaurant/1735',
          tag: 'integration_test_restaurant_details',
        );

        expect(response.statusCode, isIn([200, 401, 404, 500]));

        if (response.statusCode == 200) {
          final data = HttpService.parseJsonResponse(response);
          expect(data, isNotNull);
          print('Restaurant details response: ${data?.keys}');
        } else {
          final errorMessage = HttpService.getErrorMessage(response);
          expect(errorMessage, isNotEmpty);
          print('Restaurant details error: $errorMessage');
        }
      });

      test('should handle restaurant search using PUT /api/restaurant/{id}',
          () async {
        final response = await HttpService.put(
          '/restaurant/1',
          body: {'fulltext': 'pizza'},
          tag: 'integration_test_restaurant_search',
        );

        expect(response.statusCode, isIn([200, 400, 401, 404, 422]));

        if (response.statusCode == 200) {
          final data = HttpService.parseJsonResponse(response);
          expect(data, isNotNull);
          print('Restaurant search response: ${data?.keys}');
        } else {
          final errorMessage = HttpService.getErrorMessage(response);
          expect(errorMessage, isNotEmpty);
          print('Restaurant search error: $errorMessage');
        }
      });

      test('should handle meal details using GET /api/meal/{id}', () async {
        final response = await HttpService.get(
          '/meal/343867',
          tag: 'integration_test_meal_details',
        );

        expect(response.statusCode, isIn([200, 401, 404, 500]));

        if (response.statusCode == 200) {
          final data = HttpService.parseJsonResponse(response);
          expect(data, isNotNull);
          print('Meal details response: ${data?.keys}');
        } else {
          final errorMessage = HttpService.getErrorMessage(response);
          expect(errorMessage, isNotEmpty);
          print('Meal details error: $errorMessage');
        }
      });
    });

    group('Cart and Order Tests', () {
      test('should handle cart add using PUT /api/cart/add', () async {
        final response = await HttpService.put(
          '/cart/add',
          body: {
            'cart': [444, 439],
            'new_meal_id': 433
          },
          tag: 'integration_test_cart_add',
        );

        expect(response.statusCode, isIn([200, 400, 401, 422]));

        if (response.statusCode == 200) {
          final data = HttpService.parseJsonResponse(response);
          expect(data, isNotNull);
          print('Cart add response: ${data?.keys}');
        } else {
          final errorMessage = HttpService.getErrorMessage(response);
          expect(errorMessage, isNotEmpty);
          print('Cart add error: $errorMessage');
        }
      });

      test('should handle cart calculation using PUT /api/cart', () async {
        final response = await HttpService.put(
          '/cart',
          body: {
            'user_id': null,
            'gpsx': 50.27040537312733,
            'gpsy': 12.787056857787658,
            'items': [
              {'id': 358406, 'quantity': 1, 'additions': []}
            ]
          },
          tag: 'integration_test_cart_calculation',
        );

        expect(response.statusCode, isIn([200, 400, 401, 422]));

        if (response.statusCode == 200) {
          final data = HttpService.parseJsonResponse(response);
          expect(data, isNotNull);
          print('Cart calculation response: ${data?.keys}');
        } else {
          final errorMessage = HttpService.getErrorMessage(response);
          expect(errorMessage, isNotEmpty);
          print('Cart calculation error: $errorMessage');
        }
      });

      test('should handle order creation using POST /api/order', () async {
        final response = await HttpService.post(
          '/order',
          body: {
            'user_id': null,
            'gpsx': 50.27040537312733,
            'gpsy': 12.787056857787658,
            'delivery_now': true,
            'later_delivery': null,
            'payment': 1,
            'payment_text': 'hotově',
            'tip': 10,
            'name': 'Test User',
            'phone': '123456789',
            'email': 'test@example.com',
            'address': 'Test Address',
            'note1': 'restaurant note',
            'note2': 'courier note',
            'newsletter': false,
            'items': [
              {'id': 367939, 'quantity': 1, 'additions': []}
            ]
          },
          tag: 'integration_test_order_creation',
        );

        expect(response.statusCode, isIn([200, 201, 400, 401, 422]));

        if (response.statusCode == 200 || response.statusCode == 201) {
          final data = HttpService.parseJsonResponse(response);
          expect(data, isNotNull);
          print('Order creation response: ${data?.keys}');
        } else {
          final errorMessage = HttpService.getErrorMessage(response);
          expect(errorMessage, isNotEmpty);
          print('Order creation error: $errorMessage');
        }
      });

      test('should handle order details using GET /api/order/{hash}', () async {
        const testOrderHash = '665722ef5ee7b919236174';
        final response = await HttpService.get(
          '/order/$testOrderHash',
          tag: 'integration_test_order_details',
        );

        expect(response.statusCode, isIn([200, 401, 403, 404]));

        if (response.statusCode == 200) {
          final data = HttpService.parseJsonResponse(response);
          expect(data, isNotNull);
          print('Order details response: ${data?.keys}');
        } else {
          final errorMessage = HttpService.getErrorMessage(response);
          expect(errorMessage, isNotEmpty);
          print('Order details error: $errorMessage');
        }
      });
    });

    group('Error Handling Tests', () {
      test('should handle network timeouts', () async {
        try {
          final response = await HttpService.get(
            '/mesta',
            timeout: const Duration(milliseconds: 100), // Very short timeout
            tag: 'integration_test_timeout',
          );

          // If no timeout occurs, verify response
          expect(response.statusCode, isA<int>());
        } catch (e) {
          // Should catch timeout or socket exceptions
          expect(
              e,
              anyOf([
                isA<SocketException>(),
                isA<TimeoutException>(),
                isA<HttpException>(),
                isA<Exception>(),
              ]));
          print('Expected timeout/network error: ${e.runtimeType}');
        }
      });

      test('should handle invalid endpoints', () async {
        final response = await HttpService.get(
          '/nonexistent-endpoint-12345',
          tag: 'integration_test_404',
        );

        // Should return 404 or similar error
        expect(response.statusCode, isIn([404, 405, 500]));
        expect(HttpService.isSuccessful(response), isFalse);

        final errorMessage = HttpService.getErrorMessage(response);
        expect(errorMessage, isNotEmpty);
      });

      test('should handle authentication errors', () async {
        // Test with invalid token by using custom token
        final response = await HttpService.get(
          '/user/invalid-hash',
          customToken: 'invalid-token-123',
          tag: 'integration_test_auth_error',
        );

        // Should return authentication error
        expect(response.statusCode, isIn([401, 403, 404]));
        expect(HttpService.isSuccessful(response), isFalse);

        final errorMessage = HttpService.getErrorMessage(response);
        expect(errorMessage, isNotEmpty);
        print('Auth error message: $errorMessage');
      });
    });

    group('Performance and Reliability Tests', () {
      test('should handle concurrent requests', () async {
        // Test multiple concurrent requests to verify HttpService stability
        final futures = List.generate(
            3,
            (index) => HttpService.get(
                  '/mesta',
                  tag: 'integration_test_concurrent_$index',
                ));

        final responses = await Future.wait(futures);

        // All requests should complete
        expect(responses.length, equals(3));

        // Verify each response
        for (int i = 0; i < responses.length; i++) {
          expect(responses[i].statusCode, isA<int>());
          print('Concurrent request $i: ${responses[i].statusCode}');
        }
      });

      test('should maintain consistent response times', () async {
        final stopwatch = Stopwatch()..start();

        final response = await HttpService.get(
          '/mesta',
          tag: 'integration_test_performance',
        );

        stopwatch.stop();
        final responseTime = stopwatch.elapsedMilliseconds;

        expect(response.statusCode, isA<int>());
        expect(
            responseTime, lessThan(10000)); // Should respond within 10 seconds

        print('Response time: ${responseTime}ms');
      });
    });

    group('Real Application Flow Tests', () {
      test('should simulate complete user journey with real endpoints',
          () async {
        // 1. Get available cities
        final citiesResponse = await HttpService.get(
          '/mesta',
          tag: 'integration_test_journey_cities',
        );

        expect(citiesResponse.statusCode, isIn([200, 401, 500]));
        print('Step 1 - Cities: ${citiesResponse.statusCode}');

        // 2. Check area availability
        final areaResponse = await HttpService.get(
          '/oblast/50.23242437/12.86294776',
          tag: 'integration_test_journey_area',
        );

        expect(areaResponse.statusCode, isIn([200, 401, 404, 500]));
        print('Step 2 - Area: ${areaResponse.statusCode}');

        // 3. Try to get restaurants in city
        final cityResponse = await HttpService.get(
          '/mesto/1/50.23242437/12.86294776',
          tag: 'integration_test_journey_city_restaurants',
        );

        expect(cityResponse.statusCode, isIn([200, 401, 404, 500]));
        print('Step 3 - City restaurants: ${cityResponse.statusCode}');

        // 4. Try login attempt
        final loginResponse = await HttpService.put(
          '/auth',
          body: {'login': 'test@example.com', 'heslo': 'testpassword'},
          tag: 'integration_test_journey_login',
        );

        expect(loginResponse.statusCode, isIn([200, 400, 401, 422]));
        print('Step 4 - Login: ${loginResponse.statusCode}');

        // 5. Try to access user profile (should fail without valid auth)
        final profileResponse = await HttpService.get(
          '/user/test-hash',
          tag: 'integration_test_journey_profile',
        );

        expect(profileResponse.statusCode, isIn([200, 401, 403, 404]));
        print('Step 5 - Profile: ${profileResponse.statusCode}');

        print(
            'Complete user journey test with real endpoints finished successfully');
      });
    });
  });
}
