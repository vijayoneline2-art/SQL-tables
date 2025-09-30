create database blooddb;
use blooddb;
select * from rolemaster;

drop table user_registration_details;

drop table user_ragistration_details;
select * from user_ragistration_details;
create table user_ragistration_details
(
userid int primary key,
username varchar(200) not null,
useremail varchar(100) not null,
usercontactno varchar(20) not null,
userpasseword blob not null ,
usertype int default '1' not null,
emailsent enum('Y','N','P') default 'P' not null,
accountstatus enum ('NV','TL','AV','EX','PL') default 'NV' not null,
flag enum ('Y','N','X') default 'y',
createdate timestamp default current_timestamp,
Modified_date timestamp default current_timestamp on update current_timestamp,
constraint usertype_fk foreign key (usertype) references rolemaster(roleid)
);

drop table otp_details;
select * from otp_details;
create table otp_details
(
otpid int primary key auto_increment,
userid int not null,
otpvalue numeric(6),
flag enum ('Y','N') default 'N' not null,
createdate timestamp default current_timestamp,
modified_date timestamp default current_timestamp on update current_timestamp,
constraint userid_fk foreign key (userid) references user_ragistration_details(userid)
);

drop procedure new_ragistration;
delimiter //
create procedure new_ragistration(
in p_username varchar(500),
in p_useremail varchar(100),
in p_userpassword varchar(50),
in p_usertype int,
out rusername varchar (500),
out ruemail varchar (100),
out rotp numeric(6)
)
begin
declare v_userid int;
declare v_otp int;
insert into user_ragistration_details(username, useremail, userpassword, usertype)
values(p_username, p_useremail, p_userpassword, p_usertype);

set v_userid=last_insert_id();
set v_otp=floor(100000+rand()*900000);

insert into otp_details(userid, otpvalue) values(v_userid, v_otp);

set rusername=p_username;
set ruemail=p_useremail;
set rotp=v_otp;
end//
delimiter ;



-- NEW Code Below 
-- Uper Code is wrong

SET GLOBAL event_scheduler = ON;
CREATE EVENT IF NOT EXISTS expire_old_otps
ON SCHEDULE EVERY 1 MINUTE
DO
  UPDATE otp_details
  SET flag = 'N'
  WHERE flag = 'Y'
    AND createdate <= NOW() - INTERVAL 2 MINUTE;




select * from user_ragistration_details;

delete from otp_details where userid=30;
delete from user_ragistration_details where userid=30;

drop table user_ragistration_details;
create table user_ragistration_details
(
userid int primary key auto_increment,
username varchar(500) not null,
useremail varchar(100) not null,
userpassword blob not null,
usertype int,
email_sent enum('Y','N','P') default 'P',
account_status enum('AV','NV','TL','EX','PL') default 'NV',
invalid_count int default 0,
flag enum('Y','N','X') default 'Y',
createdate timestamp default current_timestamp,
modifydate timestamp default current_timestamp on update current_timestamp,
constraint usertype_fk foreign key(usertype) references rolemaster(roleid)
);





drop table otp_details;
select * from otp_details;
create table otp_details
(
otpid int auto_increment primary key,
userid int,
otpvalue numeric(6),
flag enum('Y','N') default 'Y',
createdate timestamp default current_timestamp,
modifydate timestamp default current_timestamp on update current_timestamp,
constraint userid_fk foreign key(userid) references user_ragistration_details(userid)
);


drop table invalid_login_details;
create table invalid_login_details
(
invalidattemptid int auto_increment primary key,
userid int,
flag enum('Y','N','X') default 'Y',
createdate timestamp default current_timestamp,
modifydate timestamp default current_timestamp on update current_timestamp,
constraint invalid_userid_fk foreign key(userid) references user_ragistration_details(userid)
);



drop procedure new_ragistration;
delimiter //
create procedure new_ragistration(
IN p_username varchar(500),
IN p_useremail varchar(100),
IN p_userpassword varchar(50),
IN p_usertype int,
OUT p_message varchar(5000)
)
begin
declare v_userid int;
declare v_otp int;
declare v_user_exist int;
   
select count(*) into v_user_exist  from user_ragistration_details where flag <> 'X' and useremail=p_useremail;
if v_user_exist = 0 then
insert into user_ragistration_details(username,useremail,userpassword,usertype)
values(p_username,p_useremail,TO_BASE64(aes_encrypt(p_userpassword,'secretdr204')),p_usertype);
       
set v_userid=last_insert_id();
set v_otp=floor(100000+rand()*900000);
   
insert into otp_details(userid,otpvalue) values(v_userid,v_otp);
        set p_message = concat('You have registered successfully!|',p_username,'|',p_useremail,'|',v_otp);
    else
set p_message=concat(p_useremail,' email id already exist!');
    end if;    
end//
delimiter ;



drop procedure email_status;
delimiter //
create procedure email_status(
IN p_userid int,
IN p_status varchar(1)
)
begin
update user_ragistration_details set email_sent=p_status where userid=p_userid;
end //
delimiter ;



 SET @message = '';
CALL new_ragistration(
'Test Pro',                -- p_username
'test@example.com',        -- p_useremail
'password123',             -- p_userpassword
1,                         -- p_usertype (e.g., 1 for regular user)
@message                   -- p_message OUT
);

SELECT @message;

-- check status details

SET GLOBAL event_scheduler = ON;
CREATE EVENT IF NOT EXISTS expire_old_otps
ON SCHEDULE EVERY 1 MINUTE
DO
  UPDATE otp_details
  SET flag = 'N'
  WHERE flag = 'Y'
    AND createdate <= NOW() - INTERVAL 2 MINUTE;


drop procedure ValidateUser;
delimiter //
create procedure ValidateUser(IN p_useremail varchar(100), IN p_userpassword varchar(100), OUT p_message varchar(5000))
begin
declare v_validlogin int;
declare v_validpassword int;
declare v_accountstatus varchar(10);
declare v_invalid_count int;


select count(*) into v_validlogin from user_ragistration_details where flag='Y' and useremail=p_useremail;

if v_validlogin >0 then
select count(*) into v_validpassword from user_ragistration_details where flag='Y' and useremail=p_useremail and cast(AES_DECRYPT(FROM_BASE64(userpassword), 'secretdr204') as char)=p_userpassword;

if v_validpassword >0 then
        select account_status into v_accountstatus from user_ragistration_details where flag='Y' and useremail=p_useremail;
        update user_ragistration_details set invalid_count=0 where flag='Y' and useremail=p_useremail;
        if v_accountstatus='AV' then
-- update user_ragistration_details set invalid_count=0 where flag='Y' and useremail=p_useremail;
set p_message=concat('AV:','You have login Successfully!');

        elseif v_accountstatus='TL' then
set p_message=concat('TL:','Your Account has been Temporary locked!');
elseif v_accountstatus='EX' then
set p_message=concat('EX:','Your account has been expired!');
elseif v_accountstatus='NV' then
set p_message=concat('NV:','Your Email Verification is pending!');
else
set p_message=concat('UE','Unknown Error');
end if;
    else
update user_ragistration_details set invalid_count=invalid_count+1 where flag='Y' and useremail=p_useremail;
select invalid_count into v_invalid_count from user_ragistration_details where flag='Y' and useremail=p_useremail;
if v_invalid_count >= 3 then
set p_message=concat('TL:','Your Account has been Temporary locked!');
else
set p_message='IP:Invalid Password!';
end if;
    end if;
else
set p_message='Invalid User! Account Not found!';
end if;
end//
delimiter ;


drop table user_account_status_log;
create table user_account_status_log
(
logid int auto_increment primary key,
useriduser_account_status_loguser_registration_detailsuser_account_status_log int,
old_status varchar(10),
new_status varchar(10),
flag varchar(1) default 'Y',
createdt timestamp default current_timestamp,
modifydt timestamp default current_timestamp on update current_timestamp,
constraint user_account_log_fk foreign key(userid) references user_ragistration_details(userid)
);


alter table user_ragistration_details
add last_login_dt timestamp;




drop trigger trg_lock_account;
DELIMITER //
CREATE TRIGGER trg_lock_account
BEFORE UPDATE ON user_ragistration_details
FOR EACH ROW
BEGIN
    IF NEW.invalid_count >= 3 AND OLD.account_status <> 'TL' THEN
        -- Set new account status
        SET NEW.account_status = 'TL';

        -- Insert log entry
        INSERT INTO user_account_status_log (
            userid,
            old_status,
            new_status,
            flag
        ) VALUES (
            OLD.userid,
            OLD.account_status,
            'TL',
            'Y'
        );
    END IF;
END//

DELIMITER ;






-- DELIMITER //

-- CREATE EVENT ev_unlock_accounts
-- ON SCHEDULE EVERY 5 MINUTE
-- DO
-- BEGIN
--     -- Step 1: Unlock accounts by updating account_status based on the log table
--     UPDATE user_ragistration_details urd
--     SET
--         urd.account_status = (
--             SELECT l.old_status
--             FROM user_account_status_log l
--             WHERE l.userid = urd.userid
--               AND l.flag = 'Y'
--               AND l.new_status = 'TL'
--               LIMIT 1
--         ),
--         urd.invalid_count = 0
--     WHERE urd.account_status = 'TL'
--       AND EXISTS (
--           SELECT 1
--           FROM user_account_status_log l
--           WHERE l.userid = urd.userid
--             AND l.flag = 'Y'
--             AND l.new_status = 'TL'
--       )
--       AND TIMESTAMPDIFF(MINUTE, urd.modifydt, NOW()) >= 30;

--     -- Step 2: Update the log table flag to 'N' for the updated users
--     UPDATE user_account_status_log l
--     SET l.flag = 'N'
--     WHERE l.flag = 'Y'
--       AND l.new_status = 'TL'
--       AND EXISTS (
--           SELECT 1
--           FROM user_ragistration_details urd
--           WHERE urd.userid = l.userid
--             AND urd.account_status != 'TL'
--       );
-- END//

-- DELIMITER ;
-- 


drop event ev_unlock_accounts;

delimiter //
CREATE EVENT ev_unlock_accounts
ON SCHEDULE EVERY 5 MINUTE
DO
BEGIN
update user_ragistration_details u
set account_status =(select old_status from user_account_status_log b where u.userid=b.userid and b.flag='Y'),
invalid_count=0
where exists (select 'x' from user_account_status_log b where u.userid=b.userid and b.flag='Y') and account_status='TL';

update user_account_status_log l set flag='N' where exists (select 'x' from user_ragistration_details u where u.userid=l.userid and flag='Y' and account_status<>'TL') and flag='Y';

END//
delimiter ;


set @message='';
call ValidateUser('gv580705@gmail.com', 'a',@message);
select @message;


select * from user_ragistration_details;

select * from rolemaster;

-- derrypt of password-- 
SELECT *,cast(AES_DECRYPT(FROM_BASE64(userpassword), 'secretdr204') as char) FROM user_ragistration_details;




select * from view_user_details;

create view view_user_details as
select userd.userid,userd.username,userd.useremail,
case userd.email_sent when 'Y' then 'Yes' when 'N' then 'No' when 'P' then 'Pending' end as "EmailStatus",
roled.rolename,
case userd.account_status
when 'AV' then 'Account Verified'
when 'NV' then 'Account Not Verified'
when 'TL' then 'Account Temporary Locked'
when 'EX' then 'Account Expired'
when 'PL' then 'Account Permanently Locked'
end as "AccountStatus",
ifnull(last_login_dt,'N/A') as lastlogindate
from user_ragistration_details userd,rolemaster roled
where
userd.usertype=roled.roleid
and userd.flag in('Y','N') and roled.flag in('Y','N');


drop procedure getallusers;

delimiter //
create procedure getallusers()
begin
select * from view_user_details;
end//
delimiter ;

drop procedure otpverify;


delimiter //
create procedure otpverify(IN p_useremail varchar(100), IN p_otpvalue int, OUT p_message varchar(5000))
 begin
declare v_otpstatus int;
    declare v_userid int;
   
    select userid into v_userid from user_ragistration_details where useremail=p_useremail and flag='Y';
select count(*) into v_otpstatus from otp_details where userid=v_userid and otpvalue=p_otpvalue and flag='Y';
   
    if v_otpstatus>0 then
    update user_ragistration_details set account_status='AV' where userid=v_userid;
    set p_message='Sucess:OTP Verified!';
    else
    set p_message='Error:OTP Verification Failed!';
    end if;
end//
delimiter ;

insert into rolemaster (roledescription,rolename) values('it','suppourt');
select*from rolemaster;

CREATE TABLE books (
    bookid INT PRIMARY KEY AUTO_INCREMENT,
    title VARCHAR(255) NOT NULL,
    author VARCHAR(150) NOT NULL,
    category VARCHAR(100) NOT NULL,
    price DECIMAL(10,2) NOT NULL,
    bokimage VARCHAR(500) NOT NULL
);

INSERT INTO books (bookid, title, author, category, price, bokimage) VALUES
(1, 'Atomic Habits', 'James Clear', 'Self Help', 399, 'https://images-na.ssl-images-amazon.com/images/I/91bYsX41DVL.jpg'),
(2, 'Rich Dad Poor Dad', 'Robert Kiyosaki', 'Finance', 299, 'https://images-na.ssl-images-amazon.com/images/I/81bsw6fnUiL.jpg'),
(3, 'Clean Code', 'Robert C. Martin', 'Programming', 550, 'https://m.media-amazon.com/images/I/41xShlnTZTL.jpg'),
(4, 'The Alchemist', 'Paulo Coelho', 'Fiction', 249, 'https://m.media-amazon.com/images/I/51Z0nLAfLmL.jpg'),
(5, 'The Lean Startup', 'Eric Ries', 'Business', 459, 'https://m.media-amazon.com/images/I/81-QB7nDh4L.jpg'),
(6, 'You Can Win', 'Shiv Khera', 'Self Help', 199, 'https://m.media-amazon.com/images/I/61QxY3Qd6pL.jpg'),
(7, 'The Psychology of Money', 'Morgan Housel', 'Finance', 320, 'https://m.media-amazon.com/images/I/71g2ednj0JL.jpg'),
(8, 'JavaScript: The Good Parts', 'Douglas Crockford', 'Programming', 475, 'https://m.media-amazon.com/images/I/51gdVAEfPUL.jpg'),
(9, 'Zero to One', 'Peter Thiel', 'Business', 499, 'https://m.media-amazon.com/images/I/71m-MxdJ2WL.jpg'),
(10, 'Think and Grow Rich', 'Napoleon Hill', 'Self Help', 189, 'https://m.media-amazon.com/images/I/61HSMrB1zJL.jpg'),
(11, 'To Kill a Mockingbird', 'Harper Lee', 'Fiction', 399, 'https://m.media-amazon.com/images/I/81aY1lxk+XL.jpg'),
(12, 'Python Crash Course', 'Eric Matthes', 'Programming', 630, 'https://m.media-amazon.com/images/I/91b7dy3-3uL.jpg');
commit;

delimiter //
create procedure getAllBooks()
begin
select bookid, title, author, category, price, bokimage from books;
end //
delimiter ;

call getAllBooks;




-- *******************************************************

select * from user_ragistration_details;

select * from otp_details order by otpid desc;

select * from user_ragistration_details where useremail LIKE '%deepak%';

delete from user_ragistration_details where userid = 28;

SELECT * FROM user_ragistration_details;

-- decode base64 to text
SELECT * FROM  user_ragistration_details

SELECT * FROM  user_ragistration_details WHERE useremail = 'deepak.pointpi@gmail.com' AND userpassword = 'deepak123' 

delete 


update user_ragistration_details set account_status = 'AV' where userid = 1