CREATE TABLE `messages` (
 `id` integer PRIMARY KEY AUTOINCREMENT NOT NULL,
 `author` text NOT NULL,
 `name` text NOT NULL,
 `body` text NOT NULL,
 `at` integer NOT NULL
);
