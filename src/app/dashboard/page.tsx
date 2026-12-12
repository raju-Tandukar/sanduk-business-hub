import { redirect } from "next/navigation";
import { createSupabaseServerClient } from "@/lib/supabase/server";
import { signOut } from "@/app/auth/actions";

export default async function DashboardPage() {
  const supabase = await createSupabaseServerClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");

  const { data: profile, error: profileError } = await supabase
    .from("user_profiles")
    .select("full_name, organization_id")
    .eq("id", user.id)
    .maybeSingle();

  if (profileError || !profile) {
    return <main className="dashboard-shell"><section className="dashboard-card">
      <h1>Account setup pending</h1>
      <p>Your sign-in succeeded, but your Sanduk organization profile has not been provisioned. Contact the system administrator.</p>
      <form action={signOut}><button className="secondary-button">Sign out</button></form>
    </section></main>;
  }

  const { data: organization } = await supabase
    .from("organizations").select("name, base_currency").eq("id", profile.organization_id).maybeSingle();
  const { data: units } = await supabase
    .from("business_units").select("id, code, name").eq("organization_id", profile.organization_id).order("name");

  return (
    <main className="dashboard-shell">
      <header className="dashboard-header">
        <div><p className="eyebrow">SANDUK BUSINESS HUB</p><h1>{organization?.name ?? "Sanduk"}</h1></div>
        <form action={signOut}><button className="secondary-button">Sign out</button></form>
      </header>
      <section className="welcome-panel">
        <p className="eyebrow">OVERVIEW</p><h2>Welcome, {profile.full_name}</h2>
        <p className="muted">Your organization workspace is connected to Supabase.</p>
        <div className="stat-row"><div><span>Primary currency</span><strong>{organization?.base_currency ?? "NPR"}</strong></div><div><span>Business units</span><strong>{units?.length ?? 0}</strong></div><div><span>Signed in as</span><strong>{user.email}</strong></div></div>
      </section>
      <section className="unit-grid">
        {(units ?? []).map((unit) => <article className="unit-card" key={unit.id}>
          <span className="unit-code">{unit.code}</span><h3>{unit.name}</h3><p className="muted">Shared catalog, inventory and accounting workspace.</p>
        </article>)}
      </section>
    </main>
  );
}
