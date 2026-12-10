-- ========================================================================================
-- QUERY 1 - SCREENING AVAILABILITY AND CORRECT TICKET PRICE
-- ========================================================================================
-- PURPOSE: Show every screening, including screenings with ZERO sales
-- JOIN connects a screening to its movie and physical theater
-- LEFT JOIN on an aggregated subquery preserves screenings with no sales 
-- COALESCE turns the missing sold-ticket count into 0
-- CASE implements the price rules from the file:
-- base 15 EUR; + 5 EUR for a 3D screening; + 3 EUR for enhanced sound
-- then a 20% discount if the movie was released MORE than 2 years 
-- before the screening date. this assumes the discount applies to the base price
-- plus surcharges
-- Price is computed from attributes, NOT copied from Ticket.Price
-- RemainingSeats= theater capacity - Schedule.TicketsSold
-- Sold from purchases recomputes the same number from the purchases, both of must be matched
-- for production concurrent booking, the Python transaction must lock and re-check 
-- availability before charging a customer
SELECT
	s.ReferenceNumber,
	m.Title AS MovieTitle,
	s.`Date` AS ScreeningDate,
	s.`Time` AS ScreeningTime,
	s.Language,
	s.ScreeningFormat,
	th.TheaterID,
	th.HasEnhancedAudioSystem,
	th.MaxOccupancy,
	s.TicketsSold,
	COALESCE(sold.SoldTickets, 0) AS SoldFromPurchases,
	th.MaxOccupancy - s.TicketsSold AS RemainingSeats,
	ROUND(
		(15
		+ CASE WHEN s.ScreeningFormat= '3D' THEN 5 ELSE 0 END 
		+ CASE WHEN th.HasEnhancedAudioSystem = TRUE THEN 3 ELSE 0 END)
		* CASE 
			WHEN m.ReleaseDate < DATE_SUB(s.`Date`, INTERVAL 2 YEAR)
				THEN 0.80
			ELSE 1.00
		  END,
		2 
	) AS ExpectedTicketPrice
FROM Schedule AS s 
JOIN Movie AS m on m.MovieID= s.MovieID
JOIN Theaters AS th ON th.TheaterID = s.TheaterID
LEFT JOIN(
	SELECT
		t.ReferenceNumber,
		SUM(pt.NumberOfTickets) AS SoldTickets
	FROM Ticket AS t 
	JOIN PaymentTicket AS pt ON pt.TicketNumber = t.TicketNumber
	GROUP BY t.ReferenceNumber
) AS sold ON sold.ReferenceNumber = s.ReferenceNumber
ORDER BY s.`Date`, s.`Time`, s.ReferenceNumber;

-- ========================================================================================
-- QUERY 2 - SEARCH SCREENINGS WITH FILTERING AND ORDERING
-- ========================================================================================
-- PURPOSE: Implements the client's "Search movie screenings" menu item
-- Filter by partial movie title, genre, screening language, date and time (from that time onward specifically)
-- Session variables let you test this query directly in TablePlus 
-- NULL means "do not apply this filter"
-- LIKE CONCAT('%', value, '%') allows a partial title or genre match
-- DATE and time columns are quoted where appropriate
-- The Python application should use bound parameters, NOT construct SQL by concatenating
-- input strings; 
SET @search_title = 'Titanic';
SET @search_genre = NULL;
SET @search_language = NULL;
SET @search_date = NULL;
SET @search_time = NULL;

SELECT
	s.ReferenceNumber,
	m.Title,
	m.Genre,
	s.`Date`,
	s.`Time`,
	s.Language,
	s.ScreeningFormat,
	th.TheaterID,
	th.HasEnhancedAudioSystem,
	th.MaxOccupancy - s.TicketsSold AS RemainingSeats,
	ROUND(
		(15
		 + CASE WHEN s.ScreeningFormat = '3D' THEN 5 ELSE 0 END 
		 + CASE WHEN th.HasEnhancedAudioSystem = TRUE THEN 3 ELSE 0 END)
		* CASE WHEN m.ReleaseDate < DATE_SUB(s.`Date`, INTERVAL 2 YEAR)
				THEN 0.80 ELSE 1.00 END,
		2 
	) AS TicketPrice
FROM Schedule AS s 
JOIN Movie AS m ON m.MovieID = s.MovieID
JOIN Theaters AS th ON th.TheaterID = s.TheaterID
WHERE (@search_title IS NULL OR m.Title LIKE CONCAT('%', @search_title, '%'))
	AND (@search_genre IS NULL OR m.Genre LIKE CONCAT('%', @search_genre, '%'))
	AND (@search_language IS NULL OR s.Language = @search_language)
	AND (@search_date IS NULL OR s.`Date` = @search_date)
	AND (@search_time IS NULL OR s.`Time` >= @search_time)
ORDER BY s.`Date`, s.`Time`, m.Title;
	
-- ========================================================================================
-- QUERY 3 - CLIENT PURCHASE HISTORY (DETAILS) 
-- ========================================================================================
-- PURPOSE: Implements the client's "View previous purchases" menu item
-- Change @client_user_id to an existing client ID for a different account
-- JOIN connects client, payment, registered method, purchased ticket lines 
-- and the actual movie/screening for which the tickets were purchased
-- NumberOfTickets is the quantity
-- The line subtotal is Price * NumberOfTickets
SET @client_user_id = 1;

SELECT
	p.PaymentID,
	p.PaymentDate,
	p.PaymentTime,
	u.Name AS ClientName,
	pm.PaymentType,
	m.Title AS MovieTitle,
	s.ReferenceNumber,
	s.`Date` AS ScreeningDate,
	s.`Time` AS ScreeningTime,
	pt.NumberOfTickets,
	t.Price AS UnitPrice,
	pt.NumberOfTickets * t.Price AS LineSubtotal,
	p.TotalAmount AS StoredPaymentTotal
FROM Payment AS p 
JOIN Users AS u ON u.UserID = p.ClientUserID
JOIN PaymentMethod AS pm 
	ON pm.PaymentMethodID = p.PaymentMethodID
	AND pm.ClientUserID = p.ClientUserID
JOIN PaymentTicket AS pt ON pt.PaymentID = p.PaymentID
JOIN Ticket AS t ON t.TicketNumber = pt.TicketNumber
JOIN Schedule AS s ON s.ReferenceNumber = t.ReferenceNumber
JOIN Movie AS m ON m.MovieID = s.MovieID
WHERE p.ClientUserID = @client_user_id
ORDER BY p.PaymentDate DESC, p.PaymentTime DESC, p.PaymentID, t.TicketNumber;

-- ========================================================================================
-- QUERY 4 - ADMIN ANALYTICS: REVENUE BY MOVIE (JOIN/GROUP BY/HAVING)
-- ========================================================================================
-- PURPOSE: Admin dashboard: identify popular and revenue-generating films
-- Multiple JOINs link purchased ticket quantities to screening and movie
-- SUM(NumberOfTickets) measures sold tickets, NOT ticket-line count
-- SUM(Price * NumberOfTickets) calculates actual sales revenue
-- GROUP BY calculates one row per movie
-- HAVING restricts results to movies that sold 2 or more tickets
-- ORDER BY ranks the most successful movies first
-- Unlike a sales report over all movies, this query excludes movies that have no purchases
-- because we use INNER JOINs deliberately
SELECT
	m.MovieID,
	m.Title AS MovieTitle,
	SUM(pt.NumberOfTickets) AS TicketsSold,
	ROUND(SUM(t.Price * pt.NumberOfTickets), 2) AS RevenueEUR,
	COUNT(DISTINCT t.ReferenceNumber) AS ScreeningsWithSales
FROM Movie AS m 
JOIN Schedule AS s ON s.MovieID = m.MovieID
JOIN Ticket AS t ON t.ReferenceNumber = s.ReferenceNumber
JOIN PaymentTicket AS pt ON pt.TicketNumber = t.TicketNumber
GROUP BY m.MovieID, m.Title
HAVING SUM(pt.NumberOfTickets) >= 2
ORDER BY RevenueEUR DESC, TicketsSold DESC, m.Title;

-- ========================================================================================
-- QUERY 5 - PAYMENT CONSISTENCY AND DATA INTEGRITY CHECK 
-- ========================================================================================
-- PURPOSE: Check that recorded TotalAmount equals the total derived from Ticket.Price
-- and PaymentTicket.NumberOfTickets for EVERY payment
-- Subquery aggregates purchase lines first, then LEFT JOIN allows the administrator to 
-- detect a payment with no ticket lines
-- CASE produces an easy-to-read status
-- In a correct test dataset all ten payments should show OK and a 0.00 DifferenceEUR;
-- a row with no lines is labeled MISSING TICKET LINES
-- This is a validation/report query
SELECT
	p.PaymentID,
	p.ClientUserID,
	p.TotalAmount AS StoredTotal,
	
	COALESCE(payment_totals.CalculatedTotal, 0.00)
		AS CalculatedTotal,
	ROUND(
		p.TotalAmount -
		COALESCE(payment_totals.CalculatedTotal, 0.00),
		2
	)AS DifferenceEUR,
	CASE 
		WHEN payment_totals.PaymentID IS NULL 
			THEN 'MISSING TICKET LINES'
		WHEN p.TotalAmount = payment_totals.CalculatedTotal 
			THEN 'OK'
		ELSE 'MISMATCH'
	END AS VerificationStatus
FROM Payment AS p 
LEFT JOIN(
	SELECT
			pt.PaymentID,
			SUM(t.Price * pt.NumberOfTickets) AS CalculatedTotal
	FROM PaymentTicket AS pt 
	JOIN Ticket AS t
		ON t.TicketNumber = pt.TicketNumber
	GROUP BY pt.PaymentID
) AS payment_totals 
	ON payment_totals.PaymentID = p.PaymentID
ORDER BY p.PaymentID;