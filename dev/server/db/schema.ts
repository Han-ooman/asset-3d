import { sqliteTable,text,integer,index } from 'drizzle-orm/sqlite-core'
export const rooms=sqliteTable('duo',{
 race:text('race'),
 code:text('code').primaryKey(),
 a:text('a').notNull(),b:text('b'),
 pa:text('pa'),pb:text('pb'),
 ta:integer('ta').notNull(),tb:integer('tb').notNull(),
 expiry:integer('expiry').notNull()
},r=>[index('duo_expiry').on(r.expiry)])
