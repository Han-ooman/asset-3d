CREATE TABLE `duo` (
	`code` text PRIMARY KEY NOT NULL,
	`a` text NOT NULL,
	`b` text,
	`pa` text,
	`pb` text,
	`ta` integer NOT NULL,
	`tb` integer NOT NULL,
	`expiry` integer NOT NULL
);
--> statement-breakpoint
CREATE INDEX `duo_expiry` ON `duo` (`expiry`);