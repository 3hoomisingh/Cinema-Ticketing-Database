# admin.py
# Everything an administrator can do, add a screening, see the schedule,
# see the remaining seats and see analytics

from datetime import datetime
import mysql.connector
from database import print_table


# 1. ADD A MOVIE SCREENING 
# shows the movies and theatre so admin knows the ids
# Checks whats typed and then goes to database
def add_screening(conn, cursor):
    print("\n--- Add a movie screening ---")

    cursor.execute("SELECT MovieID, Title, RunningTime, AvailableLanguages FROM Movie")
    print_table(["ID", "Movie", "Minutes", "Languages"], cursor.fetchall())
    cursor.execute("SELECT TheaterID, MaxOccupancy, Screenings3D FROM Theaters")
    print()
    print_table(["Theater", "Seats", "3D (1 = yes)"], cursor.fetchall())
    conn.commit()

    movie_id = input("\nMovie ID: ").strip()
    theater_id = input("Theater ID: ").strip()
    date = input("Date (YYYY-MM-DD): ").strip()
    start = input("Start time (HH:MM): ").strip()
    language = input("Language: ").strip()
    screen_format = input("Format (2D/3D): ").strip().upper()

    if not movie_id.isdigit() or not theater_id.isdigit():
        print("Movie ID and Theater ID must be numbers.")
        return
    try:
        datetime.strptime(date, "%Y-%m-%d")
        datetime.strptime(start, "%H:%M")
    except ValueError:
        print("Wrong format. Use YYYY-MM-DD and HH:MM.")
        return
    if screen_format != "2D" and screen_format != "3D":
        print("Format must be 2D or 3D.")
        return

    try:
     # CHECK 1 - does the movie exists
        cursor.execute("""
            SELECT Title, RunningTime, AvailableLanguages FROM Movie WHERE MovieID = %s
        """, (movie_id,))
        movie = cursor.fetchone()
        if movie is None:
            conn.rollback()
            print("Screening NOT added: that movie does not exist.")
            return
        title = movie[0]
        running_time = movie[1]
        available_languages = movie[2]

     # CHECK 2 - the theater exists
     # (FOR UPDATE locks the theater, so two admins can't add overlapping screenings at once)
        cursor.execute("""
            SELECT Screenings3D FROM Theaters WHERE TheaterID = %s FOR UPDATE
        """, (theater_id,))
        theater = cursor.fetchone()
        if theater is None:
            conn.rollback()
            print("Screening NOT added: that theater does not exist.")
            return
        has_3d = theater[0]

     # CHECK 3 - Language available for this movie, splitting lang by a comma ( English, Italian)
        languages = []
        for lang in available_languages.split(","):
            languages.append(lang.strip().lower())
        if language.lower() not in languages:
            conn.rollback()
            print("Screening NOT added: language must be one of:", available_languages)
            return

    # CHECK 4 -  3D only in a theater that has 3D
    # Trigger available for this in database
        if screen_format == "3D" and not has_3d:
            conn.rollback()
            print("Screening NOT added: this theater does not support 3D.")
            return

     # CHECK 5 - the movie fits in the opening hours
    # MySQL does the time maths, ADDTIME(start, running time) = end time.
        cursor.execute("""
            SELECT ADDTIME(%s, SEC_TO_TIME(%s * 60)), OpeningHours, ClosingHours
            FROM Theaters
            WHERE TheaterID = %s
              AND %s >= OpeningHours
              AND ADDTIME(%s, SEC_TO_TIME(%s * 60)) <= ClosingHours
        """, (start, running_time, theater_id, start, start, running_time))
        if cursor.fetchone() is None:
            conn.rollback()
            print("Screening NOT added:", title, "lasts", running_time,
                  "minutes and doesn't fit within the opening hours (10:00-23:59).")
            return

    # CHECK 6 - no other screening in the same theater at the same time
    # Two screenings clash if new one starts before the other ends 
        cursor.execute("""
            SELECT s.ReferenceNumber, m.Title, s.`Time`
            FROM Schedule AS s
            JOIN Movie AS m ON m.MovieID = s.MovieID
            WHERE s.TheaterID = %s
              AND s.`Date` = %s
              AND %s < ADDTIME(s.`Time`, SEC_TO_TIME(m.RunningTime * 60))
              AND s.`Time` < ADDTIME(%s, SEC_TO_TIME(%s * 60))
        """, (theater_id, date, start, start, running_time))
        clash = cursor.fetchone()
        if clash is not None:
            conn.rollback()
            print("Screening NOT added: it overlaps with screening", clash[0],
                  "(" + clash[1] + " at " + str(clash[2]) + ")")
            return

        cursor.execute("""
            INSERT INTO Schedule (TheaterID, MovieID, `Date`, `Time`, Language, ScreeningFormat)
            VALUES (%s, %s, %s, %s, %s, %s)
        """, (theater_id, movie_id, date, start, language.capitalize(), screen_format))
        conn.commit()
        print("Screening added: Ref", cursor.lastrowid, "-", title, "on", date, "at", start)
    # all checks passed then added to TicketsSold
    # Trigger schedule_before_insert runs on this insert
    # if theatre without 3D, it stops 'this theatre does not support 3D 
    # check 4 uses this, and safety net is trigger in database
    except mysql.connector.Error as error:
        conn.rollback()
        print("Database error:", error.msg)


# 2. VIEW THE SCREENING SCHEDULE 
def view_schedule(conn, cursor):
    date = input("\nDate (YYYY-MM-DD, Enter = all dates): ").strip()
    if date == "":
        date = None
    cursor.execute("""
        SELECT s.ReferenceNumber, s.`Date`, s.TheaterID, s.`Time`,
               ADDTIME(s.`Time`, SEC_TO_TIME(m.RunningTime * 60)),
               m.Title, s.Language, s.ScreeningFormat
        FROM Schedule AS s
        JOIN Movie AS m ON m.MovieID = s.MovieID
        WHERE (%s IS NULL OR s.`Date` = %s)
        ORDER BY s.`Date`, s.TheaterID, s.`Time`
    """, (date, date))
    rows = cursor.fetchall()
    conn.commit()
    print("\n--- Screening schedule ---")
    print_table(["Ref", "Date", "Theater", "Start", "End", "Movie",
                 "Language", "Format"], rows)


# 3. VIEW REMEANING CAPACITY 
# Shows seats left
def view_capacity(conn, cursor):
    cursor.execute("""
        SELECT s.ReferenceNumber, s.`Date`, s.`Time`, m.Title, s.TheaterID,
               th.MaxOccupancy, s.TicketsSold,
               th.MaxOccupancy - s.TicketsSold,
               CONCAT(ROUND(100 * s.TicketsSold / th.MaxOccupancy), '%')
        FROM Schedule AS s
        JOIN Movie AS m ON m.MovieID = s.MovieID
        JOIN Theaters AS th ON th.TheaterID = s.TheaterID
        ORDER BY s.`Date`, s.`Time`
    """)
    rows = cursor.fetchall()
    conn.commit()
    print("\n--- Remaining capacity ---")
    print_table(["Ref", "Date", "Time", "Movie", "Theater", "Capacity",
                 "Sold", "Remaining", "Full"], rows)


# 4. VIEW ANALYTICS (3 reports)
# Revenue = money per movie
# Occupany = how full movie is 
# Payment check = payment total by ticket
def revenue_by_movie(conn, cursor):
    cursor.execute("""
        SELECT m.Title, SUM(pt.NumberOfTickets),
               ROUND(SUM(t.Price * pt.NumberOfTickets), 2),
               COUNT(DISTINCT t.ReferenceNumber)
        FROM Movie AS m
        JOIN Schedule AS s ON s.MovieID = m.MovieID
        JOIN Ticket AS t ON t.ReferenceNumber = s.ReferenceNumber
        JOIN PaymentTicket AS pt ON pt.TicketNumber = t.TicketNumber
        GROUP BY m.MovieID, m.Title
        HAVING SUM(pt.NumberOfTickets) >= 2
        ORDER BY 3 DESC
    """)
    rows = cursor.fetchall()
    conn.commit()
    print("\n--- Revenue by movie (2 or more tickets sold) ---")
    print_table(["Movie", "Tickets sold", "Revenue EUR", "Screenings with sales"], rows)


def occupancy_by_movie(conn, cursor):
    cursor.execute("""
        SELECT RANK() OVER (ORDER BY SUM(s.TicketsSold) / SUM(th.MaxOccupancy) DESC),
               m.Title, COUNT(*), SUM(th.MaxOccupancy), SUM(s.TicketsSold),
               CONCAT(ROUND(100 * SUM(s.TicketsSold) / SUM(th.MaxOccupancy), 1), '%')
        FROM Schedule AS s
        JOIN Movie AS m ON m.MovieID = s.MovieID
        JOIN Theaters AS th ON th.TheaterID = s.TheaterID
        GROUP BY m.MovieID, m.Title
        ORDER BY 1
    """)
    rows = cursor.fetchall()
    conn.commit()
    print("\n--- Occupancy by movie ---")
    print_table(["Rank", "Movie", "Screenings", "Seats offered", "Seats sold",
                 "Occupancy"], rows)


def payment_check(conn, cursor):
    cursor.execute("""
        SELECT p.PaymentID, p.ClientUserID, p.TotalAmount,
               COALESCE(totals.Calculated, 0),
               CASE WHEN totals.PaymentID IS NULL THEN 'MISSING TICKET LINES'
                    WHEN p.TotalAmount = totals.Calculated THEN 'OK'
                    ELSE 'MISMATCH' END
        FROM Payment AS p
        LEFT JOIN (
            SELECT pt.PaymentID, SUM(t.Price * pt.NumberOfTickets) AS Calculated
            FROM PaymentTicket AS pt
            JOIN Ticket AS t ON t.TicketNumber = pt.TicketNumber
            GROUP BY pt.PaymentID
        ) AS totals ON totals.PaymentID = p.PaymentID
        ORDER BY p.PaymentID
    """)
    rows = cursor.fetchall()
    conn.commit()
    print("\n--- Payment check ---")
    print_table(["Payment", "Client", "Stored EUR", "Calculated EUR", "Status"], rows)


def view_analytics(conn, cursor):
    print("\n1. Revenue by movie   2. Occupancy by movie   3. Payment check")
    choice = input("Choice: ").strip()
    if choice == "1":
        revenue_by_movie(conn, cursor)
    elif choice == "2":
        occupancy_by_movie(conn, cursor)
    elif choice == "3":
        payment_check(conn, cursor)
    else:
        print("Not a valid choice.")


#  the admin menu 
def admin_menu(conn, cursor):
    choice = ""
    while choice != "5":
        print("\n=== Administrator menu ===")
        print("1. Add a movie screening")
        print("2. View the screening schedule")
        print("3. View remaining capacity")
        print("4. View analytics")
        print("5. Log out")
        choice = input("Choice: ").strip()

        if choice == "1":
            add_screening(conn, cursor)
        elif choice == "2":
            view_schedule(conn, cursor)
        elif choice == "3":
            view_capacity(conn, cursor)
        elif choice == "4":
            view_analytics(conn, cursor)
        elif choice == "5":
            print("Logged out.")
        else:
            print("Not a valid choice.")