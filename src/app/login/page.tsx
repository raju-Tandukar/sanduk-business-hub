import { signIn } from "@/app/auth/actions";

export default async function LoginPage({ searchParams }: { searchParams: Promise<{ error?: string }> }) {
  const { error } = await searchParams;
  return (
    <main className="auth-shell">
      <section className="auth-card">
        <div className="brand-mark">S</div>
        <p className="eyebrow">SANDUK BUSINESS HUB</p>
        <h1>Welcome back</h1>
        <p className="muted">Sign in to manage Sanduk Online Store and Sanduk Trading.</p>
        {error && <p className="form-error" role="alert">{error === "missing" ? "Enter your email and password." : "Email or password is incorrect."}</p>}
        <form action={signIn} className="auth-form">
          <label htmlFor="email">Email address</label>
          <input id="email" name="email" type="email" autoComplete="email" required />
          <label htmlFor="password">Password</label>
          <input id="password" name="password" type="password" autoComplete="current-password" required />
          <button type="submit">Sign in</button>
        </form>
        <p className="auth-footnote">Access is available to invited Sanduk team members only.</p>
      </section>
    </main>
  );
}
