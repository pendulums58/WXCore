-- WX25-CP1-005 あの日……あの時を……
-- あなたのエナゾーンから＜ブルアカ＞のシグニを３枚まで対象とし、それらを場に出す。次の対戦相手のターン終了時まで、あなたのすべての＜ブルアカ＞のシグニのパワーを＋5000し、あなたのすべての＜ブルアカ＞のシグニは【シャドウ（レベル３以上のシグニ）】を得る。
-- 《リコレクトアイコン》［４枚以上］その後、追加であなたのシグニ１体を対象とし、ターン終了時まで、それは【Ｓランサー】を得る。
-- （【Ｓランサー】を持つシグニがバトルでシグニをバニッシュしたとき、対戦相手のライフクロスがある場合はそれを１枚クラッシュする。無い場合は対戦相手にダメージを与える）
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
-- 《リコレクトアイコン》: 루리그 트래시의 아츠 장수. 쓰는 중인 이 아츠는 체크 존이라 세지 않는다(FAQ 1)
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and ba(x) end,tp,LOCATION_ENA,0,0,3,nil)
  end)
  e1:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) and x:IsLocation(LOCATION_ENA) then Duel.PutOnField(x,tp) end
    end
    -- [まで] 次の対戦相手のターン終了時まで. 처리할 때 장에 있던 시그니만(FAQ 2)
    for x in Duel.GetMatchingGroup(function(y) return y:IsSigni() and ba(y) end,tp,LOCATION_SIGNI,0,nil):Iter() do
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_UPDATE_POWER)
      e1:SetValue(5000)
      e1:SetReset(RESET_PHASE+PHASE_END,2)
      x:RegisterEffect(e1)
      local e2=Effect.CreateEffect(e:GetHandler())
      e2:SetType(EFFECT_TYPE_SINGLE)
      e2:SetCode(EFFECT_SHADOW)
      e2:SetValue(function(e3,y) return y~=nil and y:IsSigni() and y:GetLevel()>=3 end)
      e2:SetReset(RESET_PHASE+PHASE_END,2)
      x:GrantEffect(e2)
    end
    if recollect(tp,4) then
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SIGNI,0,1,1,nil):GetFirst()
      if tc then aux.GrantKeyword(e,tc,EFFECT_S_LANCER) end  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e1)
end
