USE cinema_project;
INSERT INTO Users (UserID, Name, Email, Password) VALUES
 
 (1,'Massimiliano Garafano','massimiliano.garafano@gmail.com','pbkdf2_sha256$600000$661bb8a15cccca724d137121d074b514$34bccd13a52fc77d8b8787232d9c42d19f8e998677cbb05326ce1eaf151a1966'),
 (2,'Fabrizio Stanco','fabrizio.stanco@gmail.com','pbkdf2_sha256$600000$c80666400a4487d9b427a29781731a20$0df4aa201314ba48356fff4427089c969ee33dbb66bf838278520af325e0e9be'),
 (3,'Ginevra Totino', 'ginevra.totino@gmail.com','pbkdf2_sha256$600000$b69593dd45386cf62974944ef3ab2a19$bd838c2e318304549e758d8005e295f77ba3793ffc92bd7aafcc6e4f608f40f7'),
 (4,'Bianca Rossi','bianca.rossi@gmail.com','pbkdf2_sha256$600000$31c3f72b9ed210b728cf83222d78090f$c7dc86a52ac35cb2f6839c09db4e032000ca92513a7de2825e70939666c7eca4'),
 (5,'Carlo Bianchi', 'carlo.bianchi@gmail.com','pbkdf2_sha256$600000$fd7691881a97d41bf654893f19ebdbe1$58cb81a053e2799e02ac42e0d1be7d208898965bdaf836ba1b7cae415f49b472'),
 (6,'Elena Conti', 'elena.conti@gmail.com','pbkdf2_sha256$600000$74c0c70eca6d4ec11e667192e1db8661$df0758e816b87f7c198f99320b0704dae049155d88eb3c682063cfb1ccb34991'),
 (7,'Giulia Romano','giulia.romano@gmail.com','pbkdf2_sha256$600000$7308c94c6a7a01d791da708242eafd22$34be13d472c0240b8f0bf4349add3b78d20d42f384161516f4d636495a5cc0ef'),
 (8,'Pietro Magri','pietro.magri@gmail.com','pbkdf2_sha256$600000$6eb1bb9c91defeb7bf7191ce2110477d$fe803b7ad660f9363464661ef9ffdeba996ad5e3f38e5be90e213571147cfc76'),
 (9,'Allegra Peluso','allegra.peluso@gmail.com','pbkdf2_sha256$600000$c20bceb7cce4d5c3154722ec357fac34$d8a4606ea4a6b6b4ae80c29b29f62b519f92f593c2d210c18bc043f2fc28f442'),
 (10, 'Salvatore Polimeni','salvatore.polimeni@gmail.com','pbkdf2_sha256$600000$8619071de71d78ef6b5bcf61d8deb34b$48e83f133ff26bf7b961872883c424534b697f6ebff22bc878c6efcf95c921ae');

 -- CLIENTS (8): a Client.UserID must already exist in Users.
 INSERT INTO Client (UserID, Address) VALUES 
 (1,'Viale Anchise, Roma'),(2,'Via del Trullo, Roma'),(3,'Via Tuscolana, Roma'),
 (4,'Via degli Aldobrandeschi, Roma'),(5,'Via Prenestina, Roma'),(6,'Via Cristoforo Colombo, Roma'),(7,'Via Paolo Monelli, Roma'),(8,'Via Castellana, Roma');

 -- ADMINS (2): same shared-key principle, with no extra columns
 INSERT INTO Administrator (UserID) VALUES (9),(10);

 -- THEATERS (4): room sizes 100 / 80 / 60 / 10 (Added 4th theater for testing purposes)
 -- Theater 2 does not support 3D, to help test format restrictions
 INSERT INTO Theaters (TheaterID, MaxOccupancy, HasEnhancedAudioSystem,TheaterAddress, OpeningHours, ClosingHours, Screenings3D) VALUES
 (1,100,TRUE,'Cinema Barberini, Piazza Barberini, Roma', '10:00:00','23:59:00',TRUE),
 (2,80,FALSE,'Cinema Barberini, Piazza Barberini, Roma', '10:00:00','23:59:00',FALSE),
 (3,60,TRUE,'Cinema Barberini, Piazza Barberini, Roma', '10:00:00','23:59:00',TRUE),
 (4,10,FALSE,'Cinema Barberini, Piazza Barberini, Roma', '10:00:00','23:59:00',FALSE);

 -- MOVIES (12): variety of languages and genres
 -- Runtime is in minutes
 INSERT INTO Movie (MovieID, OriginalLanguage, AvailableLanguages, Title, ReleaseDate, RunningTime, Genre, Description) VALUES
 (1,'English','English, Italian','Titanic','1997-12-19','195','Romance','In 1912, Rose boards the Titanic with her wealthy fiance and meets Jack, a young artist traveling in third class. As they fall in love, Rose begins to imagine a life beyond the one her family has planned for her. But danger lies ahead on the ship maiden voyage.'),
 (2,'English','English, Italian','The tourist','2010-12-10','103','Romance, Thriller','On a train to Venice, American tourist Frank (Johnny Depp) meets the mysterious Elise (Angelina Jolie). Their chance encounter takes a dangerous turn when Frank is mistaken for a wanted fugitive, drawing him into a world of intrigue and deception'),
 (3,'English','English, Italian','F1','2025-06-27','155','Drama','Decades after a crash ended his Formula 1 career, Sonny Hayes (Brad Pitt) returns to the grid to help save the struggling APXGP team. Paired with ambitious rookie Joshua Pearce (Damson Idris), he must find a way to work with a teammate who is just as determined to prove himself. With the team''s future riding on a single win, their biggest rival may be in the garage next door.'),
 (4,'English','English','The devil wears Prada','2006-06-30','109','Comedy, Drama','Aspiring journalist Andy Sachs (Anne Hathaway) lands a job at a top New York fashion magazine as assistant to its famously demanding editor, Miranda Priestly (Meryl Streep). With little interest in fashion, Andy sees the job as a stepping stone to a writing career. But as she learns to hold her own at Runway, the job starts taking over the life she hoped it would help her build.'),
 (5,'English','English, Italian','Topgun:Maverick','2022-05-27','131','Action, Drama','More than 30 years after graduating from Top gun, Navy pilot Pete Maverick Mitchell (Tom Cruise) returns to train a new generation of elite aviators for a mission few believe is possible. Among his trainees is Rooster (Miles Teller), the son of his late flying partner, Goose. As the mission approaches, Maverick must earn the young pilots trust while facing a past that still divides him and Rooster.'),
 (6,'Italian','Italian, English', 'Il fabbricante di lacrime','2024-04-04','103','Drama, Romance','After years at Sunnycreek Orphanage, Nica finally finds a home with the Milligan''s, who also take in Rigel, a guarded boy she knows from the orphanage. Nica hopes for a fresh start, but sharing a home brings their painful past back into focus. As the two grow closer, they find themselves drawn to each other in ways neither expected.'),
 (7,'Italian','Italian','La grande bellezza','2013-05-21','142','Drama','For decades, journalist Jep Gambardella has been a fixture at Rome''s most exclusive parties, living on the reputation of a single celebrated novel. As he turns 65, memories of his first love lead him to question the life that he''s built. Looking beyond the glitter of Rome''s nightlife, Jep begins to see the city with a writer''s eyes again'),
 (8,'Italian','Italian, English','La dolce vita','1960-02-05','174','Comedy, Drama','In Federico Fellini''s La dolce vita, gossip reporter Marcello Rubini spends his days chasing headlines and his nights among Rome''s movie stars, aristocrats, and intellectuals. He dreams of writing a novel, but the city''s glamorous nightlife keeps drawing him back. Over a series of encounters from dusk to dawn, Marcello begins to question what he wants from the life he is so good at covering'),
 (9,'Italian','Italian, English','Cinema Paradiso','1988-11-17','155','Comedy, Drama','After thirty years away, filmmaker Salvatore Di Vita returns to his Sicilian hometown and remembers the village cinema where he fell in love with movies. As a boy nicknamed Toto, he spent every spare moment in the projection booth, where a kindly projectionist named Alfredo taught him how to run the reels. Their friendship is at the heart of Giuseppe Tornatore''s Cinema Paradiso, a story about growing up and finding a future through film.'),
 (10,'Italian','Italian, English','Ladri di biciclette','1948-11-24','90','Drama','In postwar Rome, Antonio Ricci finally finds a job that can support his family , but it depends on one thing: his bicycle. When it is stolen on his first day, Antonio and his young son Bruno search the city to recover it. Vittorio De Sica''s Bicycle Thieves follows a father and son as a single theft puts their family s livelihood at risk.'),
 (11,'Italian','Italian','I soliti ignoti','1958-06-30','107','Comedy, Crime','In Mario Monicelli''s I soliti ignoti, a small-time boxer named Peppe recruits a motley crew of Roman crooks to rob a pawnshop. The plan sounds simple enough: break in through the wall of the apartment next door. Then they discover the apartment is occupied, and pulling off the heist starts to look like a job for professionals'),
 (12,'Italian','Italian, English','Viaggi di nozze','1995-12-15','103','Comedy','In Carlo Verdone''s Viaggi di nozze, three newlywed couples discover how quickly a honeymoon can go off script. Family demands threaten  Giovannino and Valeria''s cruise, Raniero can''t stop comparing Fosca to his first wife on their trip to Venice, and even a string of nightclubs can''t keep Ivano and Jessica from getting bored. ');

-- SCHEDULE (16): joins a movie to a theater at a particular time
 -- We intentionally leave some screenings with ZERO sales so the LEFT JOIN
 -- in query 1 can be shown working properly
 -- 16 screenings over 3 days. Theater 2 never shows 3D
 INSERT INTO Schedule (ReferenceNumber, TheaterID, MovieID, `Date`, `Time`, Language, ScreeningFormat) VALUES
 (1,1,1,'2026-11-16','11:00:00','English','3D'),
 (2,2,2,'2026-11-16','11:30:00','Italian','2D'),
 (3,3,3,'2026-11-16','12:00:00','Italian','2D'),
 (4,1,4,'2026-11-16','15:00:00','English','2D'),
 (5,2,5,'2026-11-16','15:30:00','English','2D'),
 (6,3,6,'2026-11-16','16:00:00','Italian','3D'),
 (7,1,7,'2026-11-16','19:00:00','Italian','2D'),
 (8,2,1,'2026-11-16','19:30:00','Italian','2D'),
 (9,3,2,'2026-11-16','20:00:00','English','2D'),
 (10,1,3,'2026-11-17','11:00:00','Italian','3D'),
 (11,2,4,'2026-11-17','12:00:00','English','2D'),
 (12,3,5,'2026-11-17','14:30:00','Italian','2D'),
 (13,1,6,'2026-11-17','18:00:00','English','3D'),
 (14,2,7,'2026-11-18','11:30:00','Italian','2D'),
 (15,3,1,'2026-11-18','18:30:00','English','3D'),
 (16,4,9,'2026-11-18','20:00:00','Italian','2D');

 -- PAYMENT METHODS
 -- Each client has at least one registered payment method
 -- Some clients have multiple methods
 -- Card numbers are fictional and masked
 -- Digital wallets do not require a card number
 
 INSERT INTO PaymentMethod
 (PaymentMethodID, ClientUserID, PaymentType, CardNumber, BillingAddress) VALUES
 (1,1,'Card', '**** **** **** 1101', 'Viale Anchise, Roma'),
 (2,1,'Apple Pay', NULL, 'Viale Anchise, Roma'),
 (3,2,'Card', '**** **** **** 2202', 'Via del Trullo, Roma'),
 (4,3,'Card', '**** **** **** 3303', 'Via Tuscolana, Roma'),
 (5,4,'Card', '**** **** **** 4404', 'Via degli Aldobrandeschi, Roma'),
 (6,4,'Google Pay', NULL, 'Via degli Aldobrandeschi, Roma'),
 (7,5,'Card', '**** **** **** 5505', 'Via Prenestina, Roma'),
 (8,6,'Card', '**** **** **** 6606', 'Via Cristoforo Colombo, Roma'),
 (9,7,'Card', '**** **** **** 7707', 'Via Paolo Monelli, Roma'),
 (10,7,'PayPal', NULL, 'Via Paolo Monelli, Roma'),
 (11,8,'Card', '**** **** **** 8808', 'Via Castellana, Roma');

-- Ticket- one priced line for one screening 
-- ClientUserID = the client who bought the ticket
-- it must be saame client as payment it belongs to
INSERT INTO Ticket (TicketNumber, ReferenceNumber, ClientUserID, Price) VALUES
(1,1,1,18.40),
(2,1,1,18.40),
(3,2,2,12),
(4,3,3,18.00),
(5,6,4,18.40),
(6,7,5,14.40),
(7,8,6,12.00),
(8,8,6,12.00),
(9,9,7,14.40),
(10,9,7,14.40),
(11,11,8,12.00),
(12,15,1,18.40),
(13,15,1,18.40), 
(14,16,2,12.00);

-- PAYMENT (10): completed purchases made by registered clients
-- TotalAmount = SUM(Ticket.Price * NumberOfTickets)
-- Purchases take place before the corresponding screenings
-- Payment methods must belong to the paying client

INSERT INTO Payment
(PaymentID, ClientUserID, PaymentMethodID, TotalAmount, PaymentDate, PaymentTime) VALUES
(1,1,1,55.20,'2026-11-15','12:00:00'),
(2,2,3,24.00,'2026-11-15','12:05:00'),
(3,3,4,54.00,'2026-11-15','12:10:00'),
(4,4,6,36.80,'2026-11-15','12:15:00'),
(5,5,7,14.40,'2026-11-15','12:20:00'),
(6,6,8,36.00,'2026-11-15','13:00:00'),
(7,7,9,43.20,'2026-11-15','14:35:00'),
(8,8,11,24.00,'2026-11-15','16:05:00'),
(9,1,2,55.20,'2026-11-15','17:00:00'), 
(10,2,3,108.00,'2026-11-15','18:00:00');

-- PAYMENTTICKET: links each payment to the purchased tickets
-- PaymentID references Payment
-- ClientUserID must match with both Payment's Client as well as Ticket's Client
-- TicketNumber references Ticket
-- NumberOfTickets represents the quantity purchased
-- Each ticket line belongs to one payment

INSERT INTO PaymentTicket
(PaymentID, TicketNumber, ClientUserID,  NumberOfTickets) VALUES
(1,1,1,2),
(1,2,1,1),
(2,3,2,2),
(3,4,3,3),
(4,5,4,2),
(5,6,5,1),
(6,7,6,2),
(6,8,6,1),
(7,9,7,1),
(7,10,7,2),
(8,11,8,2),
(9,12,1,2),
(9,13,1,1), 
(10,14,2,9);


UPDATE Schedule AS s
SET s.TicketsSold = (
	SELECT COALESCE(SUM(pt.NumberOfTickets), 0)
	FROM Ticket AS t
	JOIN PaymentTicket AS pt ON pt.TicketNumber = t.TicketNumber
	WHERE t.ReferenceNumber = s.ReferenceNumber
);