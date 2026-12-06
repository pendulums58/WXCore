-- WX24-P4-002 クリスタル・ダスト
-- 以下の３つを行う。
-- ①対戦相手のすべてのルリグとシグニをダウンし凍結する。
-- ②次の対戦相手のターン終了時まで、対戦相手のすべてのシグニは能力を失う。（このアーツの使用後に場に出たシグニはこの効果の影響を受けない）
-- ③このターンと次のターンの間、能力を持たない対戦相手のシグニが場を離れる場合、代わりにトラッシュに置かれる。（このアーツの使用後に場に出たシグニにもこの効果の影響を与える）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    for x in Duel.GetMatchingGroup(nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SIGNI,nil):Iter() do
      Duel.Down(x)
      Duel.Freeze(x)
    end
    -- 동결은 능력을 잃어도 남는다(FAQ 1). 나중에 얻은 능력은 가진다(FAQ 2)
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil):Iter() do
      -- [まで] 次の対戦相手のターン終了時まで
      local e1=Effect.CreateEffect(h)
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_LOSE_ABILITY)
      e1:SetReset(RESET_PHASE+PHASE_END,2)
      x:RegisterEffect(e1)
    end
    -- [の間] このターンと次のターンの間
    local e2=Effect.CreateEffect(h)
    e2:SetType(EFFECT_TYPE_FIELD)
    e2:SetCode(EFFECT_MOVE_REDIRECT)
    e2:SetTargetRange(0,LOCATION_SIGNI)
    e2:SetTarget(function(e3,x) return x:IsSigni() and not x:HasAbility() end)
    e2:SetValue(function(e3,x,from,to) if from&LOCATION_FIELD~=0 and to&LOCATION_FIELD==0 and to~=LOCATION_TRASH then return LOCATION_TRASH end end)
    e2:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(e2,tp)
  end)
  c:RegisterEffect(e1)
end
