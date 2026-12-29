CREATE TABLE "categories" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL, "color" INTEGER NOT NULL, "position" INTEGER NOT NULL DEFAULT 0, "is_fallback" INTEGER NOT NULL DEFAULT 0 CHECK ("is_fallback" IN (0, 1)));
CREATE TABLE sqlite_sequence(name,seq);
CREATE TABLE "category_keywords" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "keyword" TEXT NOT NULL UNIQUE, "category_id" INTEGER NOT NULL REFERENCES categories (id), "learned" INTEGER NOT NULL DEFAULT 0 CHECK ("learned" IN (0, 1)));
CREATE TABLE "expenses" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "amount_cents" INTEGER NOT NULL, "reason" TEXT NOT NULL, "category_id" INTEGER NOT NULL REFERENCES categories (id), "category_source" TEXT NOT NULL DEFAULT 'auto', "created_at" INTEGER NOT NULL);
CREATE TABLE "smiley_levels" ("level" INTEGER NOT NULL, "max_cents" INTEGER NULL, "face_variant" INTEGER NOT NULL, PRIMARY KEY ("level"));
CREATE TABLE "settings" ("key" TEXT NOT NULL, "value" TEXT NOT NULL, PRIMARY KEY ("key"));
CREATE INDEX expenses_created_at ON expenses (created_at);
