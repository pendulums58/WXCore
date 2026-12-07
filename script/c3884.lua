-- WX25-P1-018 合炎奇炎　タマヨリヒメ之参
-- 【自】《ターン１回》：あなたのメインフェイズの間、あなたの＜ウェポン＞のシグニ１体が場に出たとき、あなたのトラッシュから《クロスアイコン》を持つ＜ウェポン＞のシグニを１枚まで対象とし、それを場に出す。
-- 【起】《ゲーム１回》イノセンス《赤×0》：次の対戦相手のターン終了時まで、あなたのクロス状態のすべてのシグニの基本パワーを15000にし、このルリグは「【常】：あなたのクロス状態のシグニ１体が対戦相手の効果によって場を離れる場合、代わりにこのルリグはこの能力を失う。」を得る。
local s,id=GetID()
-- 얻은 【常】을 쓰면 잃는다(label 2). 두 체가 같이 떠나면 하나만(FAQ 3)
aux.LEAVE_GUARD_OPS[id]=function(ge,x) ge:SetLabel(2) end
function s.initial_effect(c)
  -- 강제. 0장을 골라도 이 턴은 끝(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    return Duel.GetTurnPlayer()==tp and Duel.GetPhase()==PHASE_MAIN
      and eg:Filter(function(x) return x:GetControler()==tp and x:IsSigni() and x:IsClass(0,RACE_WEAPON) end,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    local x=Duel.SelectTarget(tp,function(y) return y:IsSigni() and y:IsClass(0,RACE_WEAPON) and y:HasCrossIcon() end,tp,LOCATION_TRASH,0,0,1,nil):GetFirst()
    if x then Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(e1)
  -- 쓸 때 크로스 상태였던 시그니만. 나중에 크로스가 풀려도 15000(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    for x in Duel.GetMatchingGroup(function(y) return y:IsSigni() and y:IsCross() end,tp,LOCATION_SIGNI,0,nil):Iter() do
      -- [まで] 次の対戦相手のターン終了時まで
      local e1=Effect.CreateEffect(h)
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_SET_BASE_POWER)
      e1:SetValue(15000)
      e1:SetReset(RESET_PHASE+PHASE_END,2)
      x:RegisterEffect(e1)
    end
    -- [まで] 次の対戦相手のターン終了時まで 이 루리그가 얻는 【常】
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_FIELD)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EFFECT_LEAVE_GUARD)
    g:SetRange(LOCATION_LRIG)
    g:SetTargetRange(LOCATION_SIGNI,0)
    g:SetTarget(function(e2,x) return x:IsSigni() and x:IsCross() end)
    g:SetCondition(function(e2) return e2:GetLabel()~=2 end)
    g:SetReset(RESET_PHASE+PHASE_END,2)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e2)
end
