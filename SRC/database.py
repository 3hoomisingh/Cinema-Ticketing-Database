# database.py
# connection to MySQL
# checking a password against the hash in the database
# printing results as a table

import hashlib

import mysql.connector


def get_connection():
    conn = mysql.connector.connect(
        host="localhost",
        port=3306,
        user="root",
               password="YOUR_MYSQL_PASSWORD",  # put in your own MySQL password here
        database="cinema_project"
    )
    return conn

# password check
def verify_password(password, stored):
   
    parts = stored.split("$")
    iterations = int(parts[1])
    salt = bytes.fromhex(parts[2])
    saved_hash = parts[3]

    new_hash = hashlib.pbkdf2_hmac("sha256", password.encode(), salt, iterations)
    return new_hash.hex() == saved_hash

# printing aligned tables
def print_table(headers, rows):
    if len(rows) == 0:
        print("No results.")
        return

    table = [headers]
    for row in rows:
        text_row = []
        for value in row:
            if value is None:
                text_row.append("-")
            else:
                text_row.append(str(value))
        table.append(text_row)

    widths = []
    for col in range(len(headers)):
        longest = 0
        for row in table:
            if len(row[col]) > longest:
                longest = len(row[col])
        widths.append(longest)

    for i in range(len(table)):
        line = ""
        for col in range(len(headers)):
            line = line + table[i][col].ljust(widths[col] + 2)
        print(line)
        if i == 0:
            print("-" * len(line))  