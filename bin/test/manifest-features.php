<?php
// Every path cwa-manifest.json excludes exists, and a project created with less starting content keeps no file that
// uses the PHP classes it removed (#227).
// Usage (repository root): php bin/test/manifest-features.php

$manifest = json_decode(file_get_contents('cwa-manifest.json'), true, flags: JSON_THROW_ON_ERROR);
$roots = ['api/src', 'api/tests', 'api/config', 'app/app', 'app/nuxt.config.ts', 'e2e/tests'];

function files(string $root): iterable
{
    if (is_file($root)) {
        yield $root;

        return;
    }
    if (!is_dir($root)) {
        return;
    }
    $it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($root, FilesystemIterator::SKIP_DOTS));
    foreach ($it as $file) {
        $path = $file->getPathname();
        if (!str_contains($path, '/node_modules/') && preg_match('/\.(php|ya?ml|vue|ts|mjs|js)$/', $path)) {
            yield $path;
        }
    }
}

function excluded(string $path, array $excludes): bool
{
    foreach ($excludes as $e) {
        if ($path === $e || (str_ends_with($e, '/') && str_starts_with($path, $e))) {
            return true;
        }
    }

    return false;
}

// Each case: a name and the files removed.
$cases = [];
$groups = ['alwaysExclude' => $manifest['alwaysExclude']];
foreach ($manifest['content'] as $level => $config) {
    $cases[] = ['content '.$level, $config['exclude']];
    $groups['content '.$level] = $config['exclude'];
}
foreach ($manifest['ci'] as $ci => $config) {
    $groups['ci '.$ci] = $config['exclude'];
}

$failures = 0;
foreach ($groups as $group => $paths) {
    foreach ($paths as $path) {
        if (str_ends_with($path, '/') ? !is_dir($path) : !is_file($path)) {
            echo "FAIL ($group): cwa-manifest.json excludes $path, which doesn't exist\n";
            ++$failures;
        }
    }
}

foreach ($cases as [$name, $excludes]) {
    // Excluded PHP under api/src: App\<path> for a file, the App\<dir>\ namespace for a directory.
    $patterns = [];
    foreach ($excludes as $e) {
        if (!str_starts_with($e, 'api/src/')) {
            continue;
        }
        $class = 'App\\'.str_replace('/', '\\', preg_replace('#^api/src/|\.php$#', '', $e));
        $patterns[] = str_ends_with($e, '/') ? '/'.preg_quote($class, '/').'/' : '/'.preg_quote($class, '/').'\b/';
        // Same-namespace use inside api/src/Entity needs no import.
        if (preg_match('#^api/src/Entity/(\w+)\.php$#', $e, $m)) {
            $patterns[] = ['api/src/Entity/', '/\b'.$m[1].'::class\b|\??\b'.$m[1].'\s+\$/'];
        }
    }
    foreach ($roots as $root) {
        foreach (files($root) as $path) {
            if (excluded($path, $excludes)) {
                continue;
            }
            $text = file_get_contents($path);
            foreach ($patterns as $p) {
                [$scope, $regex] = is_array($p) ? $p : ['', $p];
                if (str_starts_with($path, $scope) && preg_match($regex, $text)) {
                    echo "FAIL ($name): $path is kept without it but matches $regex\n";
                    ++$failures;
                }
            }
        }
    }
}

if ($failures > 0) {
    exit(1);
}
echo "All checks passed.\n";
