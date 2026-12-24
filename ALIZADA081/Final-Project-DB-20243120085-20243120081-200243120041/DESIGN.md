# EventDesk database design

## Requirements

An organizer schedules an event at a venue. Each event offers one or more ticket types with separate prices and capacities. One booking links one attendee to one ticket type and reserves 1–10 tickets. The booking keeps the unit price at the time of purchase. Staff can cancel a confirmed booking once, which returns its tickets and records the status change.

The system manages quantities. Organizers assign capacity and check room availability before publishing. Seat selection, venue scheduling conflicts and live card payments are outside the project.

## Tables and keys

The [ER diagram](ER_Diagram.png) shows the seven core tables. Each foreign key in these tables points to one parent. A parent can have many children. For example, Campus Music Night has separate General and VIP rows.

| Table | Primary key | Foreign keys | Other unique keys |
| --- | --- | --- | --- |
| venues | venue_id | | venue_name and address together |
| organizers | organizer_id | | email |
| attendees | attendee_id | | email |
| events | event_id | organizer_id, venue_id | |
| ticket_types | ticket_type_id | event_id | event_id and type_name together |
| bookings | booking_id | attendee_id, ticket_type_id | |
| booking_audit | audit_id | booking_id | |

The customer shop adds two optional relationships. A staff-created booking can exist without a payment record, and an attendee can exist without a web account.

| Table | Primary key and foreign key | Purpose |
| --- | --- | --- |
| customer_accounts | attendee_id → attendees | At most one password hash per attendee. |
| booking_payments | booking_id → bookings | At most one payment record per booking. The unique checkout_key identifies a submitted order. |

## Normalization

- **1NF.** Each column holds one value. General and VIP have separate rows.
- **2NF.** For a ticket type, capacity and price depend on both the event and the type name. Neither value alone identifies the offer.
- **3NF.** Events reference a venue ID. The venue table stores its name and address once. A booking keeps the historical unit price because later price changes must leave past orders unchanged.
- **BCNF.** Under these business rules, each nontrivial dependency within a table starts from a superkey. For example, both `ticket_type_id` and the pair `(event_id, type_name)` identify a ticket type. Each determines the other columns in that row. In `booking_payments` both `booking_id` and `checkout_key` are candidate keys.

## Relational algebra

Selection σ filters rows, projection π chooses columns, ⋈ joins matching records, and γ groups them. In these examples B means bookings, T means ticket_types and E means events.

| Question | Expression |
| --- | --- |
| Which types are available for event 1? | π(type_name, unit_price, available)(σ(event_id = 1 ∧ available > 0)(T)) |
| Which events did attendee 1 book? | π(event_name, booking_id, status)((σ(attendee_id = 1)(B) ⋈ B.ticket_type_id = T.ticket_type_id T) ⋈ T.event_id = E.event_id E) |
| How many confirmed tickets are booked per occupied type? | γ(ticket_type_id, SUM(quantity) → total)(σ(status = 'CONFIRMED')(B)) |

## Transactions and inventory

For each ticket type, **capacity = available + confirmed quantity**. Storing availability makes it possible to lock one row while customers buy the same ticket type. A `CHECK` keeps availability between zero and capacity. Query 9 checks the full equation across tables.

- `book_tickets` locks the ticket type, checks availability and start time, then updates stock and inserts the booking in one transaction. A failed insert rolls back the stock change.
- `cancel_booking` locks the booking and checks its status before returning stock. The `audit_booking_status` trigger records the old status, new status and time. A second cancellation cannot add stock again.
- `customer_checkout` also saves a payment record. Retrying the same submitted order returns its original booking ID. The payment view shows a cancelled order as void.
- Flask uses a transaction for an event and its first ticket type, and another for an attendee and their customer account.

## Storage and access

InnoDB supplies foreign keys, row locks, rollback and crash recovery. Integer keys keep indexes compact. `DECIMAL(10,2)` stores unit prices exactly. The index `idx_events_start` supports date-range searches. The application uses the MySQL server's local time for event dates.

| MySQL role | Permissions |
| --- | --- |
| event_catalog_reader | Read the event catalog. |
| event_booking_clerk | Read the catalog and call the booking and cancellation procedures. |
| event_auditor | Read the booking audit trail. |
| event_desk_operator | Inherit clerk access, read the dashboard and shop views, insert event and account data, and call checkout. |

The application account can read the sign-in view, including password hashes, but cannot directly update ticket stock. Flask checks the session before serving staff pages and filters customer orders by attendee ID. Signed QR codes identify bookings. Staff verification reloads the booking status so a previously printed code shows a cancellation immediately.
