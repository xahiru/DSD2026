"""Fast checks that run without a MySQL server."""

import os
import secrets
from datetime import datetime
from decimal import Decimal
from unittest import TestCase
from unittest.mock import patch

from app import app, parse_event_form
from customer import registration_is_valid
from tickets import pass_signer


class FormTests(TestCase):
    event = {
        "title": "Music Night",
        "kind": "General",
        "start": "2030-12-01T18:30",
        "end": "2030-12-01T20:30",
        "price": "19.90",
        "capacity": "30",
        "venue": "1",
        "organizer": "2",
    }

    def test_event_price_is_exact(self):
        self.assertEqual(parse_event_form(self.event)["price"], Decimal("19.90"))

    def test_invalid_event_details(self):
        for change in ({"end": self.event["start"]}, {"price": "1.005"}, {"capacity": "0"}):
            with self.subTest(change=change), self.assertRaises(ValueError):
                parse_event_form(self.event | change)

    def test_registration(self):
        password = secrets.token_urlsafe()
        self.assertTrue(registration_is_valid("Alex", "alex@example.test", password))
        self.assertFalse(registration_is_valid("Alex", "invalid", password))
        self.assertFalse(registration_is_valid("Alex", "alex@example.test", "short"))


class AccessTests(TestCase):
    def setUp(self):
        self.enterContext(patch.dict(app.config, TESTING=True, SECRET_KEY=secrets.token_hex(32)))
        self.client = app.test_client()

    def test_staff_and_customer_redirects(self):
        self.assertEqual(self.client.get("/bookings").location, "/login")
        response = self.client.get("/shop/checkout/12")
        self.assertEqual(response.location, "/customer/sign-in?ticket=12")

    def test_post_requires_csrf_token(self):
        self.assertEqual(self.client.post("/login").status_code, 400)

    def test_staff_signin_clears_customer_session(self):
        password = secrets.token_urlsafe()
        with patch.dict(os.environ, APP_PASSWORD=password):
            self.client.get("/login")
            with self.client.session_transaction() as session:
                session["attendee_id"] = 1
                token = session["csrf"]
            response = self.client.post("/login", data={"password": password, "csrf": token})
        self.assertEqual(response.location, "/")
        with self.client.session_transaction() as session:
            self.assertTrue(session["signed_in"])
            self.assertNotIn("attendee_id", session)

    @patch("tickets.one", return_value=None)
    def test_customer_pass_query_includes_owner(self, query):
        with self.client.session_transaction() as session:
            session["attendee_id"] = 3
        response = self.client.get("/customer/orders/9")
        self.assertEqual(response.status_code, 404)
        sql, params = query.call_args.args
        self.assertIn("b.attendee_id = %s", sql)
        self.assertEqual(params, (9, 3))

    @patch("app.get_booking")
    def test_cancellation_invalidates_an_existing_pass(self, lookup):
        with self.client.session_transaction() as session:
            session["signed_in"] = True
            session["csrf"] = token = secrets.token_hex()
        with app.app_context():
            code = pass_signer().dumps(5)
        booking = dict(booking_id=5, full_name="Alex", event_name="Music Night", quantity=2)
        for status, label in (("CONFIRMED", b"Confirmed pass"), ("CANCELLED", b"Cancelled")):
            lookup.return_value = dict(booking, status=status)
            response = self.client.post("/verify", data={"code": code, "csrf": token})
            self.assertIn(label, response.data)
            self.assertEqual(response.headers["Cache-Control"], "no-store")

    @patch("customer.call")
    @patch("customer.get_ticket")
    def test_invalid_quantity_never_calls_checkout(self, ticket, call):
        ticket.return_value = dict(
            starts_at=datetime(2030, 12, 1),
            unit_price=Decimal("30.00"),
            available=15,
            can_book=True,
        )
        with self.client.session_transaction() as session:
            session["attendee_id"] = 5
            session["csrf"] = token = secrets.token_hex()
        data = dict(csrf=token, quantity=11, method="AT_VENUE", key=secrets.token_hex(16))
        result = self.client.post("/shop/checkout/1", data=data)
        self.assertIn(b"valid quantity", result.data)
        call.assert_not_called()
