<?php

declare(strict_types=1);

namespace App\Tests\Unit\Flysystem;

use App\Flysystem\GoogleCloudStorageFactory;
use Google\Auth\Credentials\InsecureCredentials;
use PHPUnit\Framework\TestCase;

final class GoogleCloudStorageFactoryTest extends TestCase
{
    public function testAKeyIsUsedWhenGiven(): void
    {
        $key = ['type' => 'service_account', 'project_id' => 'site-project'];
        self::assertSame(['projectId' => 'site-project', 'keyFile' => $key], (new GoogleCloudStorageFactory($key, 'bucket'))->clientOptions());
    }

    public function testNoKeyUsesApplicationDefaultCredentials(): void
    {
        self::assertSame([], (new GoogleCloudStorageFactory([], 'bucket'))->clientOptions());
    }

    public function testAnEmulatorTakesNoCredentials(): void
    {
        $options = (new GoogleCloudStorageFactory(['project_id' => 'x'], 'bucket', 'http://gcs:8000'))->clientOptions();
        self::assertSame('http://gcs:8000', $options['apiEndpoint']);
        self::assertInstanceOf(InsecureCredentials::class, $options['credentialsFetcher']);
        self::assertArrayNotHasKey('keyFile', $options);
    }
}
