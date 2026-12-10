DROP DATABASE IF EXISTS cinema_project;
CREATE DATABASE cinema_project;
USE cinema_project;
-- USERS: parent entity from the ERD. UserID is the identifier.
-- Email must be unique. Password stores a hash, not a real password.

CREATE TABLE Users (

	UserID INT AUTO_INCREMENT PRIMARY KEY,
	Name VARCHAR(100) NOT NULL,
	Email VARCHAR(255) NOT NULL UNIQUE,
	Password VARCHAR(255) NOT NULL
);
-- CLIENT: subtype of Users. Same UserID is PK and FK (1:1)
-- only clients have address

CREATE TABLE Client (

	UserID INT PRIMARY KEY,
	Address VARCHAR(255) NOT NULL,
	CONSTRAINT fk_client_user FOREIGN KEY (UserID) REFERENCES Users(UserID)
		ON DELETE CASCADE ON UPDATE CASCADE
);
-- ADMINISTRATOR: second subtype of Users (1:1 shared PK)
-- inserting a row here marks an existing user as an administrator
-- the database alone does not prevent dual client/administrator membership

CREATE TABLE Administrator (

	UserID INT PRIMARY KEY,
	CONSTRAINT fk_admin_user FOREIGN KEY (UserID) REFERENCES Users (UserID)
		ON DELETE CASCADE ON UPDATE CASCADE
);
-- THEATERS: each physical auditorium has a capacity and facilities
-- BOOLEAN is stored as TINYINT(1) in MySQL (0=false, 1=true)

CREATE TABLE Theaters (

	TheaterID INT AUTO_INCREMENT PRIMARY KEY,
	MaxOccupancy INT NOT NULL,
	HasEnhancedAudioSystem BOOLEAN NOT NULL DEFAULT FALSE,
	TheaterAddress VARCHAR(255) NOT NULL,
	OpeningHours TIME NOT NULL,
	ClosingHours TIME NOT NULL,
	Screenings3D BOOLEAN NOT NULL DEFAULT FALSE,
	CONSTRAINT chk_theater_capacity CHECK (MaxOccupancy > 0),
	CONSTRAINT chk_theater_hours CHECK (OpeningHours < ClosingHours)
);
-- MOVIE: details describing the film (not a particular showing)
-- RunningTime is measured in minutes
-- Genre and AvailableLanguages are single text attributes

CREATE TABLE Movie(

	MovieID INT AUTO_INCREMENT PRIMARY KEY,
	OriginalLanguage VARCHAR(40) NOT NULL,
	AvailableLanguages VARCHAR(255) NOT NULL,
	Title VARCHAR(200) NOT NULL,
	ReleaseDate DATE NOT NULL,
	RunningTime INT NOT NULL,
	Genre VARCHAR(70) NOT NULL,
	Description TEXT,
	CONSTRAINT chk_movie_runtime CHECK (RunningTime > 0)
);
-- SCHEDULE: one movie screening is one theater at one date/time
-- Reference Number is PK; TheaterID and MovieID are FK (many-to-one)
-- Unique(TheaterID,Date,Time) blocks 2 identical start times in one room,
-- but does NOT block screenings that overlap in duration
-- the language must be valid for the movie

CREATE TABLE Schedule(

	ReferenceNumber INT AUTO_INCREMENT PRIMARY KEY,
	TheaterID INT NOT NULL,
	MovieID INT NOT NULL,
	`Date` DATE NOT NULL,
	`Time` TIME NOT NULL,
	Language VARCHAR(40) NOT NULL,
	ScreeningFormat ENUM('2D','3D') NOT NULL,
	TicketsSold INT NOT NULL DEFAULT 0,
	CONSTRAINT chk_schedule_sold CHECK(TicketsSold >= 0),
	CONSTRAINT fk_schedule_theater FOREIGN KEY (TheaterID) REFERENCES Theaters (TheaterID),
	CONSTRAINT fk_schedule_movie FOREIGN KEY (MovieID) REFERENCES Movie (MovieID),
	CONSTRAINT uq_schedule_room_start UNIQUE (TheaterID, `Date`, `Time`),
	INDEX idx_schedule_date_time (`Date`, `Time`),
	INDEX idx_schedule_movie (MovieID)
);
-- Extra normalized table: reusable registered payment methods
-- CardNumber is MASKED test data, not a complete card number
-- PAYMENTMETHOD: one client can register MANY reusable methods
-- This extra table separates stored methods from actual transactions
-- The masked CardNumber values in the demo are NOT usable payment data
-- UNIQUE(PaymentMethodID, ClientUserID) lets Payment ensure ownership

CREATE TABLE PaymentMethod (

	PaymentMethodID INT AUTO_INCREMENT PRIMARY KEY,
	ClientUserID INT NOT NULL,
	PaymentType ENUM('Card', 'Apple Pay','Google Pay','PayPal') NOT NULL,
	CardNumber VARCHAR(25) NULL,
	BillingAddress VARCHAR(255) NOT NULL,
	CONSTRAINT fk_method_client FOREIGN KEY (ClientUserID) REFERENCES Client(UserID),
	CONSTRAINT uq_method_owner UNIQUE (PaymentMethodID, ClientUserID),
	INDEX idx_method_client (ClientUserID)
);
-- PAYMENT: one completed purchase, belonging to one client
-- FK(ClientUserID) links the paying client, and the COMPOSITE FK
-- ensures the chosen PaymentMethod belongs to that same client
-- TotalAmount is stored explicitly (not automatically calculated)
-- the payment-total validation query checks for inconsistencies

CREATE TABLE Payment (
	PaymentID INT AUTO_INCREMENT PRIMARY KEY,
	ClientUserID INT NOT NULL,
	PaymentMethodID INT NOT NULL,
	TotalAmount DECIMAL (10,2) NOT NULL,
	PaymentDate DATE NOT NULL,
	PaymentTime TIME NOT NULL,
	CONSTRAINT chk_payment_amount 
		CHECK (TotalAmount > 0),
		CONSTRAINT uq_payment_owner UNIQUE (PaymentID, ClientUserID),
		
	CONSTRAINT fk_payment_client
		FOREIGN KEY (ClientUserID)
		REFERENCES Client(UserID),
		
	CONSTRAINT fk_payment_client_method
		FOREIGN KEY (PaymentMethodID, ClientUserID)
		REFERENCES PaymentMethod(PaymentMethodID, ClientUserID)
	);
-- A Ticket row is a priced purchase line; its quantity is stored in PaymentTicket
-- TICKET: one priced line for one screening (ticket category/price)
-- A record may represent multiple seats via PaymentTicket quantity
-- For an individual seat-by-seat QR-code design you would need 
-- a different ticket model with one row and unique ID per seat
-- ClientUserID links each ticket to the client who owns it ( many tickets and have 1 client
-- It reference Client (not users) because only client buys tickets.
CREATE TABLE Ticket (

	TicketNumber INT AUTO_INCREMENT PRIMARY KEY,
	ReferenceNumber INT NOT NULL,
	ClientUserID INT NOT NULL,
	Price DECIMAL (8,2) NOT NULL,
	CONSTRAINT chk_ticket_price CHECK (Price >= 0),
	CONSTRAINT fk_ticket_schedule FOREIGN KEY (ReferenceNumber) REFERENCES Schedule(ReferenceNumber),
	CONSTRAINT fk_ticket_client FOREIGN KEY (ClientUserID) REFERENCES Client(UserID),
	CONSTRAINT uq_ticket_owner UNIQUE (TicketNumber, ClientUserID),
	INDEX idx_ticket_schedule (ReferenceNumber),
	INDEX idx_ticket_client (ClientUserID)

);
-- PAYMENTTICKET: bridge for the Payment -- For -- Ticket relationship
-- NumberOfTickets stores the quantity bought on that line
-- ClientUserID + the two composite FKs guarantee that the payment and the
-- ticket on the same line belong to the SAME client
-- UNIQUE(TicketNumber) means each ticket line belongs to one payment

CREATE TABLE PaymentTicket(
	PaymentID INT NOT NULL,
	TicketNumber INT NOT NULL,
	NumberOfTickets INT NOT NULL,
	ClientUserID INT NOT NULL, 
	PRIMARY KEY (PaymentID, TicketNumber),
	CONSTRAINT fk_pt_payment FOREIGN KEY (PaymentID, ClientUserID) REFERENCES Payment(PaymentID, ClientUserID),
	CONSTRAINT fk_pt_ticket FOREIGN KEY (TicketNumber, ClientUserID) REFERENCES Ticket(TicketNumber, ClientUserID),
	CONSTRAINT fk_pt_client FOREIGN KEY (ClientUserID) REFERENCES Client(UserID),
	INDEX idx_pt_client (ClientUserID),
	CONSTRAINT uq_ticket_one_payment UNIQUE (TicketNumber),
	CONSTRAINT chk_number_tickets CHECK (NumberOfTickets > 0)
	
);