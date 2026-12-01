<?php

namespace App\Policies;

class JadwalPolicy extends BasePolicy
{
    protected array $roles = ['admin', 'akademik', 'guru'];
}
