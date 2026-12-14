export interface ManifestChoice {
  value: string
  label: string
  hint?: string
}

export interface ManifestQuestion {
  id: string
  type: 'text' | 'select' | 'multiselect' | 'confirm'
  message: string
  placeholder?: string
  hint?: string
  default?: boolean | string
  choices?: ManifestChoice[]
}

export interface ManifestCi {
  exclude: string[]
}

export interface Manifest {
  version: string
  repo: string
  // Read only by create-cwa 0.x, which downloads this branch. Newer versions download
  // the tag matching their own version, or --ref.
  branch: string
  alwaysExclude: string[]
  questions: ManifestQuestion[]
  // Always empty; create-cwa 0.x reads it.
  features: Record<string, never>
  ci: Record<string, ManifestCi>
  // Starting content (home, empty): the files each level removes.
  content: Record<string, ManifestCi>
}

export interface Answers {
  projectName: string
  ci: string
  // kubernetes or server; none when there's no pipeline.
  deploy: string
  content: string
  // The theme and components cwa adds once the stack is up; components include what they need.
  theme: string | null
  components: string[]
}
