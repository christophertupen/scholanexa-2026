<?php

namespace App\Policies;

class AbsensiPolicy extends BasePolicy
{
    protected array $roles = ['admin', 'akademik', 'guru'];
}
