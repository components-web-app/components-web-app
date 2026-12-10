<?php

namespace App\Flysystem;

use Google\Auth\Credentials\InsecureCredentials;
use Google\Cloud\Storage\StorageClient;
use League\Flysystem\GoogleCloudStorage\GoogleCloudStorageAdapter;
use League\Flysystem\GoogleCloudStorage\UniformBucketLevelAccessVisibility;

class GoogleCloudStorageFactory
{
    public function __construct(private readonly array $keyFile, private readonly string $bucket, private readonly string $apiEndpoint = '', private readonly string $pathPrefix = '')
    {}

    public function __invoke(): GoogleCloudStorageAdapter
    {
        $storageClient = new StorageClient($this->clientOptions());
        $bucket = $storageClient->bucket($this->bucket);

        return new GoogleCloudStorageAdapter(bucket: $bucket, prefix: $this->pathPrefix, visibilityHandler: new UniformBucketLevelAccessVisibility());
    }

    /** @return array<string, mixed> */
    public function clientOptions(): array
    {
        // An emulator takes no credentials (#157).
        if ('' !== $this->apiEndpoint) {
            return ['projectId' => 'test', 'apiEndpoint' => $this->apiEndpoint, 'credentialsFetcher' => new InsecureCredentials()];
        }
        // No key: Application Default Credentials, i.e. the pod's Workload Identity on GKE.
        if ([] === $this->keyFile) {
            return [];
        }

        return ['projectId' => $this->keyFile['project_id'] ?? null, 'keyFile' => $this->keyFile];
    }
}
