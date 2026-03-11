
CREATE DATABASE login_system;

USE login_system;


CREATE TABLE usuarios (

id INT AUTO_INCREMENT PRIMARY KEY,

usuario VARCHAR(50) UNIQUE NOT NULL,

email VARCHAR(100) UNIQUE NOT NULL,

senha_hash CHAR(64) NOT NULL,

tentativas INT DEFAULT 0,

bloqueado_ate DATETIME,

criado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP

);


CREATE TABLE auditoria_login (

id INT AUTO_INCREMENT PRIMARY KEY,

usuario VARCHAR(50),

sucesso BOOLEAN,

ip VARCHAR(45),

data_login TIMESTAMP DEFAULT CURRENT_TIMESTAMP

);


CREATE TABLE recuperacao_senha (

id INT AUTO_INCREMENT PRIMARY KEY,

usuario VARCHAR(50),

token VARCHAR(100),

expira_em DATETIME,

usado BOOLEAN DEFAULT FALSE

);


CREATE VIEW vw_usuarios AS
SELECT

id,
usuario,
email,
tentativas,
bloqueado_ate,
criado_em

FROM usuarios;



DELIMITER //

CREATE PROCEDURE sp_cadastrar_usuario(

p_usuario VARCHAR(50),
p_email VARCHAR(100),
p_senha VARCHAR(255)

)

BEGIN


IF p_usuario REGEXP '^[A-Za-z ]{3,50}$' = 0 THEN
SIGNAL SQLSTATE '45000'
SET MESSAGE_TEXT = 'Usuario invalido';

END IF;



IF p_email NOT LIKE '%@gmail.com' THEN

SIGNAL SQLSTATE '45000'
SET MESSAGE_TEXT = 'Email precisa ser gmail';

END IF;




IF LENGTH(p_senha) < 4 THEN

SIGNAL SQLSTATE '45000'
SET MESSAGE_TEXT = 'Senha muito curta';

END IF;




INSERT INTO usuarios(usuario,email,senha_hash)

VALUES(p_usuario,p_email,SHA2(p_senha,256));

END //

DELIMITER ;


DELIMITER //

CREATE PROCEDURE sp_login(

p_usuario VARCHAR(50),
p_senha VARCHAR(255)

)

BEGIN

DECLARE senha_db CHAR(64);
DECLARE tentativas_db INT;
DECLARE bloqueio DATETIME;


SELECT senha_hash,tentativas,bloqueado_ate

INTO senha_db,tentativas_db,bloqueio

FROM usuarios

WHERE usuario = p_usuario;


IF senha_db IS NULL THEN

SIGNAL SQLSTATE '45000'
SET MESSAGE_TEXT='Usuario nao existe';

END IF;


IF bloqueio IS NOT NULL AND bloqueio > NOW() THEN

SIGNAL SQLSTATE '45000'
SET MESSAGE_TEXT='Conta bloqueada temporariamente';

END IF;


IF senha_db = SHA2(p_senha,256) THEN

UPDATE usuarios

SET tentativas = 0

WHERE usuario = p_usuario;


INSERT INTO auditoria_login(usuario,sucesso,ip)

VALUES(p_usuario,TRUE,'LOCALHOST');


SELECT 'Login realizado com sucesso' AS mensagem;


ELSE

UPDATE usuarios

SET tentativas = tentativas + 1

WHERE usuario = p_usuario;


SELECT tentativas INTO tentativas_db

FROM usuarios

WHERE usuario = p_usuario;


IF tentativas_db >= 3 THEN

UPDATE usuarios

SET bloqueado_ate = DATE_ADD(NOW(), INTERVAL 15 MINUTE)

WHERE usuario = p_usuario;

END IF;


INSERT INTO auditoria_login(usuario,sucesso,ip)

VALUES(p_usuario,FALSE,'LOCALHOST');


SIGNAL SQLSTATE '45000'
SET MESSAGE_TEXT='Senha incorreta';

END IF;

END //

DELIMITER ;


DELIMITER //

CREATE PROCEDURE sp_solicitar_recuperacao(

p_usuario VARCHAR(50)

)

BEGIN

DECLARE token_gerado VARCHAR(100);

SET token_gerado = UUID();


INSERT INTO recuperacao_senha(usuario,token,expira_em)

VALUES(

p_usuario,

token_gerado,

DATE_ADD(NOW(), INTERVAL 30 MINUTE)

);


SELECT token_gerado AS token;

END //

DELIMITER ;


DELIMITER //

CREATE PROCEDURE sp_resetar_senha(

p_token VARCHAR(100),
p_nova_senha VARCHAR(255)

)

BEGIN

DECLARE usuario_db VARCHAR(50);


SELECT usuario INTO usuario_db

FROM recuperacao_senha

WHERE token = p_token

AND usado = FALSE

AND expira_em > NOW();


IF usuario_db IS NULL THEN

SIGNAL SQLSTATE '45000'
SET MESSAGE_TEXT='Token invalido ou expirado';

END IF;


UPDATE usuarios

SET senha_hash = SHA2(p_nova_senha,256),
tentativas = 0,
bloqueado_ate = NULL

WHERE usuario = usuario_db;


UPDATE recuperacao_senha

SET usado = TRUE

WHERE token = p_token;


SELECT 'Senha alterada com sucesso' AS mensagem;

END //

DELIMITER ;


CALL sp_cadastrar_usuario('Billie Eilish','billieeilish@gmail.com','wildflower');

CALL sp_cadastrar_usuario('XXXTENTACION','xxxtentacion@gmail.com','changes');

CALL sp_cadastrar_usuario('Lil Nas X','lilnasx@gmail.com','montero');

CALL sp_cadastrar_usuario('Maria Mena','mariamena@gmail.com','missyoulove');










































