# client.py
# Everything a client can do, search, buy tickets, see purchases, search most popular movies
# manage payment methods (add and remove) (Transaction)

from datetime import datetime
import mysql.connector
from database import print_table

#Returns what user just typed and entered or it skips the filter
def ask(question):
    answer = input(question).strip()
    if answer == "":
        return None
    return answer


# 1. SEARCH MOVIE SCREENINGS (Query 2)
# Prints the dates we have in the database so the user knows what to type
# Cheks the format first so we don't get a MySQL error 
def search_screenings(conn, cursor):
    print("\n--- Search screenings (press Enter to skip a filter) ---")
    title = ask("Title contains: ")
    genre = ask("Genre contains: ")
    language = ask("Language (English / Italian): ")

    cursor.execute("SELECT DISTINCT `Date` FROM Schedule ORDER BY `Date`")
    dates = ""
    for row in cursor.fetchall():
        dates = dates + str(row[0]) + "  "
    print("Available dates:", dates)

    date = ask("Date (YYYY-MM-DD): ")
    time = ask("From time (HH:MM): ")

    try:
        if date is not None:
            datetime.strptime(date, "%Y-%m-%d")
        if time is not None:
            datetime.strptime(time, "%H:%M")
    except ValueError:
        print("Wrong format. Use YYYY-MM-DD and HH:MM.")
        return

    # the % lets tyoe just the part of the title and search it up for eg.'%tit%' finds Titanic
    title_pattern = None
    if title is not None:
        title_pattern = "%" + title + "%"
    genre_pattern = None
    if genre is not None:
        genre_pattern = "%" + genre + "%"

    # This is the Query 2, with %s instead of @variables.
    # "%s IS NULL OR ..." if the user left it empty, it skip the filter
    # That's why every value is in list twice
    cursor.execute("""
        SELECT s.ReferenceNumber, m.Title, s.TheaterID, s.`Date`, s.`Time`,
               s.Language, s.ScreeningFormat,
               IF(th.HasEnhancedAudioSystem, 'yes', 'no'),
               ROUND((15
                      + CASE WHEN s.ScreeningFormat = '3D' THEN 5 ELSE 0 END
                      + CASE WHEN th.HasEnhancedAudioSystem = TRUE THEN 3 ELSE 0 END)
                     * CASE WHEN m.ReleaseDate < DATE_SUB(s.`Date`, INTERVAL 2 YEAR)
                            THEN 0.80 ELSE 1.00 END, 2),
               th.MaxOccupancy - s.TicketsSold
        FROM Schedule AS s
        JOIN Movie AS m ON m.MovieID = s.MovieID
        JOIN Theaters AS th ON th.TheaterID = s.TheaterID
        WHERE (%s IS NULL OR m.Title LIKE %s)
          AND (%s IS NULL OR m.Genre LIKE %s)
          AND (%s IS NULL OR s.Language = %s)
          AND (%s IS NULL OR s.`Date` = %s)
          AND (%s IS NULL OR s.`Time` >= %s)
        ORDER BY s.`Date`, s.`Time`
    """, (title, title_pattern, genre, genre_pattern, language, language,
          date, date, time, time))
    rows = cursor.fetchall()
    # Here we commit even after a SELECT, otherwise the next search shows old seat numbers
    conn.commit()

    print()
    print_table(["Ref", "Movie", "Theater", "Date", "Time", "Language",
                 "Format", "Enhanced sound", "Price EUR", "Seats left"], rows)


# 2. BUY TICKETS = TRANSACTION
# Step 1-6 Transaction: we lock the screening, checking the seats, create the ticket and payment, adding tickets to TicketsSold, commit everything together and rollback if anything goes wrong
def book_tickets(conn, cursor, user_id, ref, quantity, method_id):
    try:
        # STEP 1  LOCK the screening with FOR UPDATE 
        # we only lock the Schedule row, if someone else tries buying the same screening
        # they have to WAIT here until we commit or roll back (tested this with 2 terminals)
        # then a normal select for capacity, title and price, no lock needed cause they don't change
        # can only pay with a payment method belonging to the client, not someone elses
        cursor.execute("""
            SELECT TicketsSold FROM Schedule
            WHERE ReferenceNumber = %s
            FOR UPDATE
        """, (ref,))
        locked = cursor.fetchone()
        if locked is None:
            conn.rollback()
            print("That screening does not exist.")
            return
        sold = locked[0]

        cursor.execute("""
            SELECT th.MaxOccupancy, m.Title,
                   ROUND((15
                          + CASE WHEN s.ScreeningFormat = '3D' THEN 5 ELSE 0 END
                          + CASE WHEN th.HasEnhancedAudioSystem = TRUE THEN 3 ELSE 0 END)
                         * CASE WHEN m.ReleaseDate < DATE_SUB(s.`Date`, INTERVAL 2 YEAR)
                                THEN 0.80 ELSE 1.00 END, 2)
            FROM Schedule AS s
            JOIN Theaters AS th ON th.TheaterID = s.TheaterID
            JOIN Movie AS m ON m.MovieID = s.MovieID
            WHERE s.ReferenceNumber = %s
        """, (ref,))
        screening = cursor.fetchone()
        capacity = screening[0]
        title = screening[1]
        price = screening[2]

        cursor.execute("""
            SELECT PaymentMethodID FROM PaymentMethod
            WHERE PaymentMethodID = %s AND ClientUserID = %s
        """, (method_id, user_id))
        if cursor.fetchone() is None:
            conn.rollback()
            print("Invalid payment method: it is not one of yours.")
            return



        # STEP 2 - Check if there are enough seats
        # we read the number after the lock, so if someone else bought tickets in the meantime, we see it here
        seats_left = capacity - sold
        if quantity > seats_left:
            conn.rollback()
            print("Not enough seats: you asked for", quantity, "but only", seats_left, "left.")
            return

        # Shows total and asks yes/no before paying
        total = price * quantity
        print(quantity, "x", title, "at", price, "EUR =", total, "EUR")
        answer = input("Confirm? (y/n): ").strip().lower()
        if answer != "y":
            conn.rollback()
            print("Purchase cancelled. Nothing was charged.")
            return


        # STEP 3 - CREATE the purchase: Ticket, then payment, then paymentTicket
        # PaymentTicket goes last because it needs the id of the other two
        cursor.execute("""
            INSERT INTO Ticket (ReferenceNumber, ClientUserID, Price)
            VALUES (%s, %s, %s)
        """, (ref, user_id, price))
        ticket_number = cursor.lastrowid      # the ID MySQL gave the new ticket

        cursor.execute("""
            INSERT INTO Payment (ClientUserID, PaymentMethodID, TotalAmount, PaymentDate, PaymentTime)
            VALUES (%s, %s, %s, CURDATE(), CURTIME())
        """, (user_id, method_id, total))
        payment_id = cursor.lastrowid

        cursor.execute("""
            INSERT INTO PaymentTicket (PaymentID, TicketNumber, ClientUserID, NumberOfTickets)
            VALUES (%s, %s, %s, %s)
        """, (payment_id, ticket_number, user_id, quantity))


        # STEP 4 - UPDATE the tickets to TicketsSold
        # Our trigger Schedule_before_update runs here and checks if TicketsSold would go over MaxOccupancy, and it stops with " This screnning is sold out"
        # Step two does the same check, the trigger is a prtection if someone changes the database directly.
        cursor.execute("""
            UPDATE Schedule SET TicketsSold = TicketsSold + %s
            WHERE ReferenceNumber = %s
        """, (quantity, ref))

        # STEP 5 - COMMIT: everything is saved together and the lock is gone
        conn.commit()
        print("Purchase", payment_id, "confirmed:", quantity, "ticket(s), total", total, "EUR.")

        # STEP 6 - ROLLBACK if MySQL gives an error, we undo everything e.g. our trigger, or waiting too long
    except mysql.connector.Error as error:
        conn.rollback()
        print("Database error:", error.msg, "- nothing was charged.")


def buy_tickets(conn, cursor, user_id):
        # asks the questions, book_tickets does the actual transaction
    print("\n--- Buy tickets (use Search first to find the Ref) ---")
    ref = input("Screening Ref: ").strip()
    quantity = input("Number of tickets: ").strip()
    if not ref.isdigit() or not quantity.isdigit() or int(quantity) == 0:
        print("Please type whole numbers (at least 1 ticket).")
        return

    print("\nYour payment methods:")
    methods = list_payment_methods(conn, cursor, user_id)
    if len(methods) == 0:
        print("You have no payment method yet. Add one first (option 4).")
        return
    method_id = input("Payment method ID: ").strip()
    if not method_id.isdigit():
        print("Please type a number.")
        return

    book_tickets(conn, cursor, user_id, int(ref), int(quantity), int(method_id))


# 3. VIEW PREVIOUS PURCHASES (Query 3)
# User id is used from login to check own purchases
def view_purchases(conn, cursor, user_id):
    cursor.execute("""
        SELECT p.PaymentID, p.PaymentDate, m.Title, s.`Date`, s.`Time`,
               pt.NumberOfTickets, t.Price, pt.NumberOfTickets * t.Price, pm.PaymentType
        FROM Payment AS p
        JOIN PaymentMethod AS pm ON pm.PaymentMethodID = p.PaymentMethodID
        JOIN PaymentTicket AS pt ON pt.PaymentID = p.PaymentID
        JOIN Ticket AS t ON t.TicketNumber = pt.TicketNumber
        JOIN Schedule AS s ON s.ReferenceNumber = t.ReferenceNumber
        JOIN Movie AS m ON m.MovieID = s.MovieID
        WHERE p.ClientUserID = %s
        ORDER BY p.PaymentDate DESC, p.PaymentTime DESC
    """, (user_id,))
    rows = cursor.fetchall()
    conn.commit()

    print("\n--- Your previous purchases ---")
    print_table(["Payment", "Paid on", "Movie", "Screening", "Time",
                 "Tickets", "Unit EUR", "Subtotal EUR", "Paid with"], rows)


# 4. MANAGE PAYMENT METHODS
# shows the client's payment methods, lets add or remove, and checks format of card no. and billing add 
# no card number fo google,apple and paypal. Saves only last 4 digits of card no.
def list_payment_methods(conn, cursor, user_id):
    cursor.execute("""
        SELECT PaymentMethodID, PaymentType, CardNumber, BillingAddress
        FROM PaymentMethod
        WHERE ClientUserID = %s
    """, (user_id,))
    rows = cursor.fetchall()
    conn.commit()
    print_table(["ID", "Type", "Card", "Billing address"], rows)
    return rows


def add_payment_method(conn, cursor, user_id):
    print("Types: 1. Card  2. Apple Pay  3. Google Pay  4. PayPal")
    choice = input("Choose a type (1-4): ").strip()
    if choice == "1":
        payment_type = "Card"
    elif choice == "2":
        payment_type = "Apple Pay"
    elif choice == "3":
        payment_type = "Google Pay"
    elif choice == "4":
        payment_type = "PayPal"
    else:
        print("Not a valid type.")
        return

    card_number = None     # Apple Pay, Google Pay and PayPal doesn't have card no.
    if payment_type == "Card":
        digits = input("Card number: ").replace(" ", "")
        if not digits.isdigit() or len(digits) < 13 or len(digits) > 19:
            print("A card number has 13 to 19 digits.")
            return
        card_number = "**** **** **** " + digits[-4:]   

    billing = input("Billing address (Enter = your own address): ").strip()
    if billing == "":
        cursor.execute("SELECT Address FROM Client WHERE UserID = %s", (user_id,))
        billing = cursor.fetchone()[0]

    cursor.execute("""
        INSERT INTO PaymentMethod (ClientUserID, PaymentType, CardNumber, BillingAddress)
        VALUES (%s, %s, %s, %s)
    """, (user_id, payment_type, card_number, billing))
    conn.commit()
    print("Payment method added.")

# Can delete own info 
# checks card info is not deleted if used for payments
def remove_payment_method(conn, cursor, user_id):
    method_id = input("ID of the payment method to remove: ").strip()
    if not method_id.isdigit():
        print("Please type a number.")
        return
    try:
        cursor.execute("""
            DELETE FROM PaymentMethod 
            WHERE PaymentMethodID = %s AND ClientUserID = %s   
        """, (method_id, user_id))
        if cursor.rowcount == 0:     
            conn.rollback()
            print("You have no payment method with that ID.")
        else:
            conn.commit()
            print("Payment method removed.")
    except mysql.connector.IntegrityError:
        conn.rollback()
        print("This method was used for past payments, so it cannot be removed.")

def manage_payment_methods(conn, cursor, user_id):
    choice = ""
    while choice != "3":
        print("\n--- Your payment methods ---")
        list_payment_methods(conn, cursor, user_id)
        print("\n1. Add   2. Remove   3. Back")
        choice = input("Choice: ").strip()
        if choice == "1":
            add_payment_method(conn, cursor, user_id)
        elif choice == "2":
            remove_payment_method(conn, cursor, user_id)
        elif choice != "3":
            print("Not a valid choice.")


# 5. MOST POPULAR MOVIES (extra) 
# Adds ticket per movie and shows top 5 
def popular_movies(conn, cursor):
    cursor.execute("""
        SELECT m.Title, m.Genre, SUM(pt.NumberOfTickets) AS TicketsSold
        FROM Movie AS m
        JOIN Schedule AS s ON s.MovieID = m.MovieID
        JOIN Ticket AS t ON t.ReferenceNumber = s.ReferenceNumber
        JOIN PaymentTicket AS pt ON pt.TicketNumber = t.TicketNumber
        GROUP BY m.MovieID, m.Title, m.Genre
        ORDER BY TicketsSold DESC, m.Title
        LIMIT 5
    """)
    rows = cursor.fetchall()
    conn.commit()
    print("\n--- Most popular movies ---")
    print_table(["Movie", "Genre", "Tickets sold"], rows)


# THE CLIENT MENU
def client_menu(conn, cursor, user_id):
    choice = ""
    while choice != "6":
        print("\n=== Client menu ===")
        print("1. Search movie screenings")
        print("2. Buy tickets")
        print("3. View previous purchases")
        print("4. Manage payment methods")
        print("5. Most popular movies")
        print("6. Log out")
        choice = input("Choice: ").strip()

        if choice == "1":
            search_screenings(conn, cursor)
        elif choice == "2":
            buy_tickets(conn, cursor, user_id)
        elif choice == "3":
            view_purchases(conn, cursor, user_id)
        elif choice == "4":
            manage_payment_methods(conn, cursor, user_id)
        elif choice == "5":
            popular_movies(conn, cursor)
        elif choice == "6":
            print("Logged out.")
        else:
            print("Not a valid choice.")