# Cinema Project- Movie Ticketing System

Group 18 Select us, Databases & Big Data

**Our project structure:**

- `ER_diagram` ER model and assumptions
- `cinema_final_test_credentials`  Login details of Admins & Clients
- `Presentation draft`

**SQL**

- `schema.sql` created database, tables, keys and constraints
- `data.sql` test data
- `triggers.sql` two triggers (extra)
- `queries.sql` five SQL queries

**SRC**

- `main.py` starting screen, login, open the correct menu
- `database.py` connection to MySQL, password check, printing tables
- `client.py` client menu and transaction
- `admin.py` administrator menu and analytics

`README.md`

## 1. How to create and populate the database

Used MySQL on localhost port 3306, and ran files from TablePlus

Run the files in this order

1. schema.sql - delete any old cinema_project, database, create a new one and create all tables, with primary keys, foreign keys and constraints.
2. data.sql - Inserts the made test data. 12 Movies, 4 theatres, 10 users ( 8 client, 2 admin), payment methods, 16 screenings, past purchases.
3. triggers.sql - creates 2 triggers on the Schedule table. In TablePlus run them one at a time.

**TablePlus**

1. Open TablePlus and connect to the local MySQL server, (host `127.0.0.1`, port `3306`, user `root`)
2. Open schema.sql, copy in editor and run everything
3. Clear the editor and do the same with data.sql, ignore the Where clause warning and run it. ( the statement means to update every screening
4. Clear the editor, and run the first rigger from triggers.sql. clean the editor and run the second one.
5. Refresh, now the database cinema_project should show 10 tables.

## 2. How to run the Python application

You need: python 3 or dev tool that supports python (we used VScode)

Import all the python SRC files and save them.(admin.py, client.py, database.py, main.py)

1. To connect to the MySQL database, open the `database.py` file. They are set to host localhost, port 3306, user root, password `password`, database cinema_project. Change the password line to your password
2. Now run the `main.py` file.
3. The start screen appears

   ```
   === Cinema Barberini - Ticketing System ===
   1. Log in
   2. Close the program
   ```

   Type 1 and press Enter
4. Log in with one of the test accounts. All of them are in `cinema_final_test_credentials.csv`; these 3 are enough to see if everything works.

   | Role | Email | Password |
   | --- | --- | --- |
   | Client | massimiliano.garafano@gmail.com | Cinema!GlQgcH2Erld6Ov5r7 |
   | Client | ginevra.totino@gmail.com | Cinema!XzD4T8TbF6X5xSZX7 |
   | Administrator | allegra.peluso@gmail.com | Cinema!CNmhrGhriIjYuHy57 |

   The password is visible while typing, so that it can be pasted. And 3 wrong attempts will close the program and takes it back the start screen
5. App will open the Client or Admin menu basing on the login credentials

**CLIENT MENU**

1. Search movie screenings - press Enter to skip any filter. If no filter applied(skipping all of them) lists every screening with its reference number, price and seats left.
2. Buy tickets - type the screening's Ref from the search, the number of tickets needed, and one of payment method IDs, then confirm with y.
3. View previous purchases
4. Manage payment method - to add or remove a card, Apple Pay, Google Pay or PayPal.
5. Most popular movies
6. Log out

**ADMINISTRATOR MENU**

1. Add a movie screening - the movies and theatres are listed first, then type the movie ID, theatre ID, date in YYYY-MM-DD, start time HH:MM, language and format 2D/3D.
2. View screening schedule - press Enter for all dates or type one date
3. View remaining capacity
4. View analytics - revenue by movie, occupancy by movie or payment check
5. Log out

Log out will bring you back to the start screen, where another user can login. Otherwise choose 2 on the start screen to close the program.

## 6. Assumptions made during database design

- **Roles** - Client and Admin are types of Users and share their UserID as primary and Foreign key.
- **Login** - Every email is different/unique, and the password column stores a hash password, never the normal text
- **Multi-valued attributes** - A movie's genre and available languages can have several values. We can store them separated by comma, instead of extra rows or table
- **Screening** - Schedule connects a movie with a theatre depending on a specific time, language and format. Movie and theatre can still be kept without any screenings, and screenings without tickets sold.
- **Opening hours** - theatres stores its open and close time from 10:00 to 23:59 in our data
- **Tickets sold** - TicketsSold is stored on Schedule instead of being counted each time. I cannot be negative (checked) and will not exceed theatres seat capacity (trigger)
- **Payment methods** - Saved payment methods have their own table PaymentMethod, so a client can have multiple saves. Cardnumber does work for Apple Pay, Google Pay and Paypal, and for cards only 4 digits are stored.
- **One client everywhere** - Ticket, payment and PaymentTicket also store the client's ID with foreign keys, so the payment and tickets will always belong to the same client.
- **Stored Amount** - The ticket price and total amount are stored as soon as the purchase is made, so the past purchases do not change if the prices are changed later.

## 7. How the booking transaction is implemented and tested

### Implementation

Buying tickets is done by `book_tickets()` in `client.py` .

The Autocommit is not there, so the entire purchase is one transaction and python checks when to commit or rollback

**Steps**

1. **Lock** we put a lock on the screening row with `SELECT ticketsSold From Schedule WHERE ReferenceNumber = %s FOR UPDATE`
2. **Check** - checks that there are enough seats left and the payment method belongs to this client. The client sees the total amount and decided to complete or not.
3. **Create** - adds the purchase to `Ticket`, then `Payment`, and then `PaymentTicket`
4. **Update** - adding ticket to `TicketSold`
5. **Commit** - Everything is saved at once and the lock is released
6. **Rollback** - if anything goes wrong like ( no such screening, not their payment method, no enough seats, client doesn't confirm payment by typing 'n' or and MySQL error) it roll back and nothing is saved

**Why `FOR UPDATE` is needed** - without the lock, two clients could both, at the same time see 1 seat left, and both buy it, so an extra seat would be sold in a theater. With the lock, it makes the second client wait, then when they retry it shows that no seat is available.

**Triggers** - as a backup, two triggers in trigger.sql stop TicketSold from going over the capacity and stop 3D screenings in theaters without 3D, even if someone edits the database directly. If someone tries to do so, it roll back.

### Testing

We tested each case by running the python application and the checking the tables in TablePlus

**Test**


| Test | How we tested it | Password |
| --- | --- | --- |
| Invalid login | Typing a wrong password | "Invalid email or password", shows attempts left, back to start screen after 3 attempts |
| Invalid payment method | Putting wrong payment ID | "Invalid payment method" rolled back |
| Invalid screening | As administrator, overlapping screening than an existing on | Gets refused, nothing gets added |
| More tickets than available | Asked for 200 tickets for a screening 1 | "Not enough seats" rolled back |
| Rollback after failed transaction | After failed purchase we check Payment, Ticket and schedule.TicketsSold in TablePlus | Nothing had changed |
| Concurrency test for purchase of last ticket | Trying to buy same ticket as 2 clients, at the same time (two terminals) | One purchase succeeded, the other failed |

**Concurrency test in detail** ( screening 16: theatre 4, 10 seats, 9 already sold out)

1. Resetting the database so the screening 19 has 9 sold tickets.
2. Opening 2 terminals and running `python src/main.py` in both.
3. Log in as 2 different clients, one client the left terminal and one client on the right terminal
4. Left terminal choose 2.Buy tickets, Ref 16, 1 ticket, choose a payment method and stop when it asks for Confirm?(y/n). The transaction now holds the lock on screening 16
5. Right terminal : so the same, it shows Not enough seats. The transaction had rolled back .
6. In TablePlus, run `SELECT TicketsSold FROM Schedule WHERE ReferenceNumber = 16` and check the data
TicketsSold should be 10, not 11. Only one payment is stored, and no ticket or payment is saved for the second client.

