/*********************************************************
   Author: Kevin R
   Date: 02/03/2026
   Description: This is a sql example that will demonstrate DDL, DML, and db audit queries.
   This is just for fun
*********************************************************/

DROP DATABASE IF EXISTS [BruteForceDemo]
GO 

CREATE DATABASE [BruteForceDemo]
GO 

USE [BruteForceDemo]
GO 

-- Remove the exising tables if they exist for a clean run
IF OBJECT_ID('SecurityIncidents') IS NOT NULL DROP TABLE [SecurityIncidents];
IF OBJECT_ID('LoginAttempts') IS NOT NULL DROP TABLE [LoginAttempts];
IF OBJECT_ID('Devices') IS NOT NULL DROP TABLE [Devices];
IF OBJECT_ID('Users') IS NOT NULL DROP TABLE [Users];
GO

/*********************************************************
Creates the sample tables for users, devices,login attempts, security incidents
*********************************************************/

CREATE TABLE [Users] (
    [UserId] INT IDENTITY PRIMARY KEY,
    [Username] VARCHAR(50) UNIQUE NOT NULL,
    [Email] VARCHAR(100),
    [IsActive] BIT DEFAULT 1,
    [CreatedDate] DATETIME DEFAULT GETUTCDATE()
);

CREATE TABLE [Devices] (
    [DeviceId] INT IDENTITY PRIMARY KEY,
    [UserId] INT,
    [DeviceName] VARCHAR(100),
    [LastSeen] DATETIME,
    FOREIGN KEY ([UserId]) REFERENCES [Users]([UserId])
);

CREATE TABLE [LoginAttempts] (
    [AttemptId] INT IDENTITY PRIMARY KEY,
    [UserId] INT,
    [AttemptTime] DATETIME DEFAULT GETUTCDATE(),
    [IPAddress] VARCHAR(45),
    [Success] BIT,
    FOREIGN KEY ([UserId]) REFERENCES [Users]([UserId])
);

CREATE TABLE [SecurityIncidents] (
    [IncidentId] INT IDENTITY PRIMARY KEY,
    [UserId] INT,
    [IncidentType] VARCHAR(100),
    [Description] VARCHAR(500),
    [CreatedDate] DATETIME DEFAULT GETUTCDATE(),
    [Resolved] BIT DEFAULT 0,
    FOREIGN KEY ([UserId]) REFERENCES [Users]([UserId])
);
GO

/*********************************************************
 Creates sample data from the previously defined tables (I used AI for this)
**********************************************************/

INSERT INTO [Users] ([Username], [Email])
VALUES 
('jdoe','jdoe@company.com'),
('asmith','asmith@company.com');

INSERT INTO [Devices] ([UserId], [DeviceName], [LastSeen])
VALUES
(1,'Laptop-JD', GETUTCDATE()),
(2,'Desktop-AS', GETUTCDATE());

-- Create test attempts. Only one IP was able to login successfully
-- Other attempts are suppose to indicate a bots attempts

INSERT INTO [LoginAttempts] ([UserId], [IPAddress], [Success])
VALUES
(1,'192.168.1.10',1),
(1,'192.168.1.10',0),
(1,'192.168.1.10',0),
(1,'192.168.1.10',0),
(1,'192.168.1.10',0),
(1,'192.168.1.10',0),
(2,'10.0.0.5',1);

-- Insert a security incident that shows a Brute Force Attempt (unsuccessful attempts in previous query)

INSERT INTO [SecurityIncidents] ([UserId], [IncidentType], [Description])
VALUES
(1,'Brute Force Attempt','Multiple failed login attempts detected');

-- This updates the security incidents table once the issue has been resoved, the Resolved flag is set to true

UPDATE [SecurityIncidents]
SET [Resolved] = 1
WHERE [IncidentId] = 1;

GO

/*******************************************************************
These are useful audit queries that can be run against the DDL above
*******************************************************************/

--Indicates users that have failed login attempts
SELECT
    [u].[Username],
    COUNT(*) AS [FailedAttempts]
FROM [LoginAttempts] [la]
JOIN [Users] [u] ON [la].[UserId] = [u].[UserId]
WHERE [la].[Success] = 0
GROUP BY [u].[Username]
HAVING COUNT(*) >= 5;

-- Active users with no recent activity
SELECT [Username], [CreatedDate]
FROM [Users]
WHERE [IsActive] = 1
AND [CreatedDate] < DATEADD(year,-1,GETUTCDATE());

-- Incidents that still need to be resolved
SELECT *
FROM [SecurityIncidents]
WHERE [Resolved] = 0;

GO

/*******************************************************
Creates stored procedures that could be used for audits
********************************************************/

CREATE OR ALTER PROCEDURE [GetUserIncidentSummary]
    @UserId INT
AS
BEGIN
    SELECT
        [u].[Username],
        COUNT([i].[IncidentId]) AS [IncidentCount]
    FROM [Users] [u]
    LEFT JOIN [SecurityIncidents] [i] ON [u].[UserId] = [i].[UserId]
    WHERE [u].[UserId] = @UserId
    GROUP BY [u].[Username];
END;
GO

-- Executes the stored proc above
EXEC [GetUserIncidentSummary] @UserId = 1;
