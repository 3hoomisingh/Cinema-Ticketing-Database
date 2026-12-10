# main.py
# This is the file we run
# It  does the login and opens the client or the admin menu.

from database import get_connection, verify_password
from client import client_menu
from admin import admin_menu


# User does not pic their role, we check in the database
# If Id is in administrator their admin, if its in client they are a client
def find_role(cursor, user_id): 
    cursor.execute("SELECT UserID FROM Administrator WHERE UserID = %s", (user_id,))
    if cursor.fetchone() is not None:
        return "admin"

    cursor.execute("SELECT UserID FROM Client WHERE UserID = %s", (user_id,))
    if cursor.fetchone() is not None:
        return "client"

    return None


# Leaving the password visible cause the getpass doesn't allow pasting 
# using %s so the email is sent as a parameter, not glued into the SQL (no SQL injection)
# same message for a wrong email and a wrong password, so noone can guess which emails are in the database
def login(cursor):
    email = input("Email: ").strip()
    password = input("Password: ")

    cursor.execute("SELECT UserID, Name, Password FROM Users WHERE Email = %s", (email,))
    row = cursor.fetchone()

    if row is None:
        return None
    if not verify_password(password, row[2]):
        return None

    user_id = row[0]
    name = row[1]
    role = find_role(cursor, user_id)
    return (user_id, name, role)


# One person logs in, uses their menu and logs out. 
# 3 attempts allowes, then back to the start screen.

# The autocommit is off so the selects already opened a transaction
# Commit here so the menus start with fresh data
def start_session(conn, cursor):
   
    user = None
    attempts = 0
    while user is None and attempts < 3:
        user = login(cursor)
        attempts = attempts + 1
        if user is None:
            print("Invalid email or password. Attempts left:", 3 - attempts)

    if user is None:
        print("Too many failed attempts. Back to the start screen.")
        return

    user_id = user[0]
    name = user[1]
    role = user[2]
    print("\nWelcome,", name + "! Your role:", role)
    conn.commit()

# opening menu matching the role 
    if role == "admin":
        admin_menu(conn, cursor)
    elif role == "client":
        client_menu(conn, cursor, user_id)
    else:
        print("This account has no role.")


# One connection and one cursor for the whole program
# the main loop is here so the next person can log in without restarting everything
def main():
    conn = get_connection()
    cursor = conn.cursor()

    choice = ""
    while choice != "2":
        print("\n=== Cinema Barberini - Ticketing System ===")
        print("1. Log in")
        print("2. Close the program")
        choice = input("Choice: ").strip()

        if choice == "1":
            start_session(conn, cursor)
        elif choice == "2":
            print("Goodbye!")
        else:
            print("Not a valid choice.")

    cursor.close()
    conn.close()


main()