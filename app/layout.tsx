import "./globals.css";
import type { Metadata } from "next";
export const metadata: Metadata = { title: "The Magic Invention 2027", description: "A global youth innovation initiative — from ideas to prototypes to impact." };
export default function RootLayout({children}:{children:React.ReactNode}) { return <html lang="ar" dir="rtl"><body>{children}</body></html>; }