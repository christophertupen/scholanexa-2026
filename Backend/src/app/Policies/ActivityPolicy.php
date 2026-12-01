<?php

namespace App\Policies;

class ActivityPolicy extends BasePolicy
{
    protected array $roles = ['admin', 'akademik'];
}
