-- WX25-CP1-029 227号温泉郷の運営記録！
-- あなたのデッキの上からカードを５枚見る。その中から＜ブルアカ＞のカードを２枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。その後、この方法で緑の＜ブルアカ＞のカードを１枚以上手札に加えた場合、あなたの手札からレベル２以下の＜ブルアカ＞のシグニを１枚まで場に出す。ターン終了時まで、この方法で場に出たシグニのパワーを＋3000し、そのシグニは【ランサー】を得る。
-- （【ランサー】を持つシグニがバトルでシグニをバニッシュしたとき、対戦相手のライフクロスを１枚クラッシュする）
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local sg,rest=aux.ExcavateToHand(tp,5,ba,0,2,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    if sg:Filter(function(x) return x:IsColor(COLOR_GREEN) end,nil):GetCount()==0 then return end
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and ba(x) and x:IsLevelBetween(0,2) and Duel.CanPutAll(Group.CreateGroup(x),tp) end,tp,LOCATION_HAND,0,nil)
    local x=Duel.SelectCards(tp,g,0,1):GetFirst()
    if not (x and Duel.PutOnField(x,tp) and x:IsLocation(LOCATION_SIGNI)) then return end
    -- [まで] ターン終了時まで
    aux.AddPower(e,x,3000)
    aux.GrantKeyword(e,x,EFFECT_LANCER)
  end)
  c:RegisterEffect(e1)
end
