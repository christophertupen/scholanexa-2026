<?php

namespace App\Policies;

class KelasPolicy extends BasePolicy
{
    protected array $roles = ['admin', 'akademik'];
}
