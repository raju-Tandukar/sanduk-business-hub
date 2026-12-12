import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "Sanduk Business Hub",
  description: "Centralized business management for Sanduk Online Store and Sanduk Trading."
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  );
}
