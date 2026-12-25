export function SettingsPage() {
  return (
    <div className="space-y-4">
      <div>
        <h1 className="text-2xl font-bold">Settings &amp; Compliance</h1>
        <p className="text-sm text-[#52716B]">Clinical references, organization details, and Play Store links.</p>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-2 gap-4 text-sm">
        <div className="bg-white rounded-2xl p-6 border border-[#D5E4DF] space-y-2">
          <h2 className="font-bold text-base text-[#147D73]">Organization</h2>
          <div><strong>College:</strong> Ayya Nadar Janaki Ammal College</div>
          <div><strong>Departments:</strong> Physical Education &amp; Computer Applications (UG &amp; PG)</div>
          <div><strong>Developer:</strong> Try-It-Studio</div>
        </div>

        <div className="bg-white rounded-2xl p-6 border border-[#D5E4DF] space-y-2">
          <h2 className="font-bold text-base text-[#147D73]">Clinical &amp; Privacy</h2>
          <div><strong>Guideline:</strong> NICE NG246 WHtR bands + BMI ≥ 35 doctor advisory</div>
          <div><strong>Photo Storage:</strong> Zero cloud photo uploads (on-device only)</div>
          <div>
            <strong>Privacy Policy:</strong>{' '}
            <a href="/privacy.html" target="_blank" rel="noreferrer" className="text-[#147D73] underline font-mono">
              /privacy.html
            </a>
          </div>
          <div>
            <strong>Web Account Deletion:</strong>{' '}
            <a href="/delete-account.html" target="_blank" rel="noreferrer" className="text-[#147D73] underline font-mono">
              /delete-account.html
            </a>
          </div>
        </div>
      </div>
    </div>
  );
}
