export const en = {
  siteName: "JOBY",
  siteDescription: "Discover job opportunities on JOBY.",
  nav: { home: "Home", jobs: "Jobs", download: "Get the app", switchLocale: "العربية" },
  home: { title: "Find your next job", subtitle: "Browse open roles without creating an account.", cta: "Browse jobs" },
  jobs: {
    title: "Jobs",
    emptyTitle: "No jobs to show yet",
    emptyBody: "Job listings will appear here once publishing is available.",
    lockedDescription: "Details are available in the JOBY mobile app.",
    loading: "Loading jobs…",
  },
  download: {
    title: "Get JOBY for Android",
    subtitle: "Build your profile and get discovered by companies.",
    benefits: ["A profile with your CV and links", "Daily games and rewards", "Get discovered by companies"],
    cta: "Get it on Google Play",
    comingSoon: "The Google Play link is coming soon.",
  },
  errors: {
    title: "Something went wrong",
    body: "Please try again.",
    retry: "Try again",
    notFoundTitle: "Page not found",
    notFoundBody: "The page you are looking for does not exist.",
    backHome: "Back to home",
  },
};

export type Dictionary = typeof en;
