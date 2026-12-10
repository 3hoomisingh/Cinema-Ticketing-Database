-- triggers.sql
-- 2 triggers so that if data is changed without the app, the database will still stop overselling and wrong 3D screens
USE cinema_project;


-- trigger 1, doesn't allow to sell more tickets than the theater has seats
-- python already checks this in the booking transaction, this is just a backup for database
-- in case someone changes the table directly 
CREATE TRIGGER schedule_before_update
BEFORE UPDATE ON Schedule
FOR EACH ROW
BEGIN
  IF NEW.TicketsSold > (SELECT MaxOccupancy FROM Theaters
                        WHERE TheaterID = NEW.TheaterID) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This screening is sold out';
  END IF;
END;


-- trigger 2, a 3D screening can only go in a theater that has 3D
-- need a trigger for this because a CHECK can't look at another table (Theaters)
CREATE TRIGGER schedule_before_insert
BEFORE INSERT ON Schedule
FOR EACH ROW
BEGIN
  IF NEW.ScreeningFormat = '3D'
     AND (SELECT Screenings3D FROM Theaters
          WHERE TheaterID = NEW.TheaterID) = FALSE THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This theater does not support 3D';
  END IF;
END;